#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

ROOT="$PWD"

IMAGE="${1:?Docker image required}"
PREFIX="${2:?Report prefix required}"

[[ "$PREFIX" =~ ^[a-zA-Z0-9_-]+$ ]]

TRIVY="$(cat security/.trivy-image)"

CACHE="${TRIVY_CACHE:-gateshield-trivy-cache}"

mkdir -p reports

REPORT="reports/$PREFIX-trivy.json"

rm -f "$REPORT"

docker image inspect "$IMAGE" >/dev/null

docker volume inspect "$CACHE" >/dev/null

TEMP="$(mktemp -d)"

trap 'rm -rf -- "$TEMP"' EXIT

echo "===== EXPORT IMAGE: $IMAGE ====="

docker save "$IMAGE" -o "$TEMP/image.tar"

echo "===== TRIVY VULNERABILITY SCAN ====="

SCAN_EXIT=0

docker run --rm \
    --memory 1200m \
    --cpus 1.5 \
    -v "$TEMP:/scan:ro" \
    -v "$CACHE:/root/.cache/trivy" \
    "$TRIVY" image \
    --input /scan/image.tar \
    --scanners vuln \
    --severity HIGH,CRITICAL \
    --timeout 15m \
    --format json \
    --exit-code 42 \
    > "$REPORT" || SCAN_EXIT=$?

case "$SCAN_EXIT" in
    0|42) ;;
    *)
        echo "ERROR: Scanner execution failed"
        exit 1
        ;;
esac

FINDINGS="$(python3 - "$REPORT" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    report = json.load(f)

results = report.get("Results")

assert isinstance(results, list)
assert results, "Missing scan results"

assert any(
    item.get("Class") == "os-pkgs"
    for item in results
), "OS package scan coverage missing"

high = 0
critical = 0

for result in results:
    for vuln in result.get("Vulnerabilities") or []:
        severity = vuln.get("Severity")

        if severity == "HIGH":
            high += 1
        elif severity == "CRITICAL":
            critical += 1

print(high + critical)
PY
)"

echo "Image: $IMAGE"
echo "HIGH/CRITICAL findings: $FINDINGS"

if [ "$SCAN_EXIT" -eq 42 ] \
    || [ "$FINDINGS" -gt 0 ]; then

    echo "IMAGE SECURITY GATE: BLOCKED"
    exit 42
fi

echo "IMAGE SECURITY GATE: PASS"
