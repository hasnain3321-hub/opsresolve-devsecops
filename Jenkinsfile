pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 45, unit: 'MINUTES')
    }

    environment {
        BACKEND_IMAGE = "opsresolve-ci-backend:${BUILD_NUMBER}"
        PROXY_IMAGE = "opsresolve-ci-proxy:${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate') {
            steps {
                sh '''
                    set -eu

                    mkdir -p reports

                    for script in scripts/*.sh
                    do
                        bash -n "$script"
                    done

                    test -s Dockerfile
                    test -s nginx/Dockerfile
                    test -s requirements.lock
                    test -s security/.semgrep-image
                    test -s security/.gitleaks-image
                    test -s security/.trivy-image
                    test -s security/.zap-image

                    python3 -m json.tool \
                        security/dast-policy.json >/dev/null

                    docker version
                '''
            }
        }

        stage('Source Security') {
            steps {
                sh '''
                    ./scripts/source-security-gate.sh \
                        app jenkins-source
                '''
            }
        }

        stage('Git History Security') {
            steps {
                sh './scripts/history-security-gate.sh'
            }
        }

        stage('Business Tests') {
            steps {
                sh './scripts/business-tests.sh'
            }
            post {
                always {
                    junit allowEmptyResults: true,
                        testResults: 'reports/business-tests.xml'
                }
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build \
                        -t "$BACKEND_IMAGE" .

                    docker build \
                        -t "$PROXY_IMAGE" ./nginx
                '''
            }
        }

        stage('Container Security') {
            steps {
                sh '''
                    ./scripts/image-security-gate.sh \
                        "$BACKEND_IMAGE" jenkins-backend

                    ./scripts/image-security-gate.sh \
                        "$PROXY_IMAGE" jenkins-proxy
                '''
            }
        }

        stage('Dynamic Security') {
            steps {
                sh '''
                    ./scripts/dast-gate.sh \
                        "$BACKEND_IMAGE" \
                        "$PROXY_IMAGE" \
                        jenkins-dast
                '''
            }
        }

        stage('Release Eligibility') {
            steps {
                echo 'All mandatory security stages passed.'
                echo 'OpsResolve is eligible under the lab release policy.'
                echo 'Production deployment is not performed.'
            }
        }
    }

    post {
        always {
            archiveArtifacts(
                artifacts: 'reports/*.json,reports/*.html,reports/*.xml',
                allowEmptyArchive: true
            )

            sh '''
                docker image rm "$BACKEND_IMAGE" \
                    >/dev/null 2>&1 || true

                docker image rm "$PROXY_IMAGE" \
                    >/dev/null 2>&1 || true
            '''
        }

        success {
            echo 'OPSRESOLVE SECURITY PIPELINE: SUCCESS'
        }

        failure {
            echo 'OPSRESOLVE SECURITY PIPELINE: RELEASE BLOCKED'
        }
    }
}
