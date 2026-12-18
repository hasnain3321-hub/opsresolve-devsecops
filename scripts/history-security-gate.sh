#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"

GITLEAKS="$(cat security/.gitleaks-image)"

mkdir -p reports

rm -f reports/history-gitleaks.json

git rev-parse --verify HEAD >/dev/null

test "$(git rev-parse --is-shallow-repository)" = false

echo "Commits available:"

git rev-list --count --all

SCAN_EXIT=0

docker run --rm \
    --network none \
    --memory 512m \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -v "$ROOT:/repo:ro" \
    -v "$ROOT/security:/policy:ro" \
    -v "$ROOT/reports:/reports:rw" \
    "$GITLEAKS" \
    git /repo \
    --log-opts="--all" \
    --config /policy/gitleaks.toml \
    --report-format json \
    --report-path /reports/history-gitleaks.json \
    --redact=100 \
    --exit-code 42 \
    --no-banner || SCAN_EXIT=$?

case "$SCAN_EXIT" in
    0|42) ;;
    *) echo "Scanner execution failed"; exit 1 ;;
esac

COUNT="$(python3 - <<'PY'
import json

with open("reports/history-gitleaks.json") as f:
    report = json.load(f)

assert isinstance(report, list)

print(len(report))
PY
)"

echo "Historical secret findings: $COUNT"

if [ "$SCAN_EXIT" -eq 42 ] || [ "$COUNT" -gt 0 ]; then
    echo "HISTORY SECURITY GATE: BLOCKED"
    exit 42
fi

echo "HISTORY SECURITY GATE: PASS"
