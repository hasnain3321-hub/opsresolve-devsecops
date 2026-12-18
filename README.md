# OpsResolve

### Secure IT Incident Management with Automated DevSecOps

OpsResolve is a portfolio-grade IT incident management
application integrated with an automated DevSecOps
pipeline and policy-based security gates.

## Business Problem

Organizations need a centralized platform to manage
internal IT incidents while preventing insecure
software releases.

OpsResolve demonstrates how business functionality
and automated security verification can coexist
within a single application delivery workflow.

## Application Features

- Create and resolve support tickets
- Department and priority classification
- Incident search and filtering
- Resolution analytics
- Persistent SQLite database
- Responsive dashboard with light and dark modes
- Historical security assessment dashboard

## Technology Stack

| Component | Technology |
|---|---|
| Backend | FastAPI, Python |
| Frontend | HTML, CSS, JavaScript |
| Database | SQLite |
| Reverse Proxy | Nginx |
| Containers | Docker, Docker Compose |
| CI Automation | Jenkins |
| SAST | Semgrep |
| Secret Detection | Gitleaks |
| Container Security | Trivy |
| DAST | OWASP ZAP |
| Automation | Bash, Python |
| Version Control | Git, GitHub |

## CI Pipeline

1. Checkout
2. Validate
3. Source Security
4. Git History Security
5. Business Tests
6. Docker Build
7. Container Security
8. Dynamic Security
9. Release Eligibility

## Verified Security Assessment

| Metric | Result |
|---|---|
| Jenkins Build #1 | SUCCESS |
| Pipeline stages | 9/9 passed |
| Business tests | 12/12 passed |
| Semgrep findings | 0 |
| Source secret findings | 0 |
| Historical secret findings | 0 |
| Backend HIGH/CRITICAL findings | 67 to 0 |
| Proxy HIGH/CRITICAL findings | 9 to 0 |
| Combined container findings | 76 to 0 |
| Detected finding reduction | 100% |
| Combined image size reduction | 28.47% |
| ZAP passive rules passed | 60 |
| Reviewed informational alerts | 2 |
| Blocking DAST alerts | 0 |
| Existing incident records preserved | 12/12 |

Verified CI commit:
161d208b72f6e7be7f05e4b30bed24cf2248a091

Assessment date: 19 December 2026.

The final dashboard images were also checked locally
using the mandatory security gates.

## Security Hardening

- Non-root containers
- Read-only root filesystems
- Linux capabilities dropped
- No new privileges
- Digest-pinned base images
- Multi-stage Docker build
- Parameterized SQL queries
- Input validation
- Content Security Policy
- Anti-clickjacking protection
- Isolated dynamic security scanning
- Persistent database volume
- Verified SQLite backup

## Run Locally

Prerequisites: Docker and Docker Compose.

    git clone https://github.com/hasnain3321-hub/opsresolve-devsecops.git
    cd opsresolve-devsecops
    docker compose up -d --build --wait

Find the assigned local dashboard port:

    docker compose port proxy 8080

Optional demo data:

    docker compose exec backend python scripts/seed-demo.py

Check application status:

    docker compose ps

## Security Limitations

This is a local educational DevSecOps project,
not a production-certified application.

The security dashboard presents historical results,
not continuous live security monitoring.

OWASP ZAP uses passive baseline scanning.
Two informational alerts were reviewed and permitted
under the documented lab policy.

Full active penetration testing, comprehensive DOM XSS
testing, authentication and production HTTPS are
outside the current project scope.

Zero detected findings does not guarantee the absence
of vulnerabilities.

## Author

Syed Muhammad Hasnain Abbas Naqvi

DevOps and DevSecOps Portfolio

100 Days DevOps Academy - Day 39

GitHub: https://github.com/hasnain3321-hub
