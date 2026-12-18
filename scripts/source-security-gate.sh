#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"
TARGET="${1:-app}"
PREFIX="${2:-source}"

test -d "$TARGET"

[[ "$PREFIX" =~ ^[a-zA-Z0-9_-]+$ ]]

TARGET="$(realpath "$TARGET")"

mkdir -p reports

SEMGREP="$(cat security/.semgrep-image)"
GITLEAKS="$(cat security/.gitleaks-image)"

SAST_REPORT="reports/$PREFIX-semgrep.json"
SECRET_REPORT="reports/$PREFIX-gitleaks.json"

rm -f "$SAST_REPORT" "$SECRET_REPORT"

echo "===== SEMGREP SCAN ====="

docker run --rm \
    --network none \
    --memory 1g \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -e SEMGREP_SEND_METRICS=off \
    -e SEMGREP_ENABLE_VERSION_CHECK=0 \
    -v "$TARGET:/src:ro" \
    -v "$ROOT/security:/policy:ro" \
    "$SEMGREP" \
    semgrep scan \
    --config /policy/semgrep.yml \
    --metrics off \
    --disable-version-check \
    --no-git-ignore \
    --strict \
    --jobs 1 \
    --json \
    /src > "$SAST_REPORT"

SAST_COUNT="$(python3 - "$SAST_REPORT" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    report = json.load(f)

assert not report.get("errors"), "Scan errors"
assert isinstance(report["results"], list)
assert report["paths"]["scanned"], "No files scanned"

print(len(report["results"]))
PY
)"

echo "SAST findings: $SAST_COUNT"

echo "===== GITLEAKS SCAN ====="

SECRET_EXIT=0

docker run --rm \
    --network none \
    --memory 512m \
    --user "$(id -u):$(id -g)" \
    -v "$TARGET:/src:ro" \
    -v "$ROOT/security:/policy:ro" \
    -v "$ROOT/reports:/reports:rw" \
    "$GITLEAKS" \
    dir /src \
    --config /policy/gitleaks.toml \
    --report-format json \
    --report-path "/reports/$PREFIX-gitleaks.json" \
    --redact=100 \
    --exit-code 42 \
    --no-banner || SECRET_EXIT=$?

case "$SECRET_EXIT" in
    0|42) ;;
    *)
        echo "ERROR: Gitleaks execution failed"
        exit 1
        ;;
esac

SECRET_COUNT="$(python3 - "$SECRET_REPORT" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    report = json.load(f)

assert isinstance(report, list)

print(len(report))
PY
)"

echo "Secret findings: $SECRET_COUNT"

if [ "$SECRET_EXIT" -eq 42 ] \
    || [ "$SAST_COUNT" -gt 0 ] \
    || [ "$SECRET_COUNT" -gt 0 ]; then

    echo "SECURITY GATE: BLOCKED"
    exit 42
fi

echo "SECURITY GATE: PASS"
