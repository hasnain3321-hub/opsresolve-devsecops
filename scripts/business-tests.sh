#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

BASE="$(sed -n 's/^ARG PYTHON_BASE=//p' Dockerfile)"

test -n "$BASE"

mkdir -p reports

docker run --rm \
    --memory 768m \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -e PYTHONDONTWRITEBYTECODE=1 \
    -e OPSRESOLVE_DB=/tmp/opsresolve-test.db \
    -v "$PWD:/workspace:ro" \
    -v "$PWD/reports:/reports:rw" \
    -w /workspace \
    "$BASE" \
    sh -ec '
        python -m venv /tmp/test-venv

        /tmp/test-venv/bin/pip install \
            --no-cache-dir \
            -r requirements.lock \
            "pytest>=8,<10" \
            "httpx>=0.28,<1"

        /tmp/test-venv/bin/pip check

        /tmp/test-venv/bin/python -m pytest \
            -q \
            -p no:cacheprovider \
            --junitxml=/reports/business-tests.xml
    '
