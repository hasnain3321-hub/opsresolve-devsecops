#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

BACKEND_IMAGE="${1:?Backend image required}"
PROXY_IMAGE="${2:?Proxy image required}"
PREFIX="${3:-dast}"

[[ "$PREFIX" =~ ^[a-zA-Z0-9_-]+$ ]]

docker image inspect "$BACKEND_IMAGE" >/dev/null
docker image inspect "$PROXY_IMAGE" >/dev/null

ZAP="$(cat security/.zap-image)"

RUN_ID="$(date +%s)-$$"

NETWORK="opsresolve-dast-$RUN_ID"
BACKEND="opsresolve-backend-$RUN_ID"
PROXY="opsresolve-proxy-$RUN_ID"

mkdir -p reports

rm -f "reports/$PREFIX.json" \
      "reports/$PREFIX.html"

cleanup() {
    docker rm -f "$PROXY" "$BACKEND" \
        >/dev/null 2>&1 || true

    docker network rm "$NETWORK" \
        >/dev/null 2>&1 || true
}

trap cleanup EXIT

docker network create --internal "$NETWORK"

docker run -d \
    --name "$BACKEND" \
    --network "$NETWORK" \
    --network-alias backend \
    --read-only \
    --cap-drop ALL \
    --security-opt no-new-privileges:true \
    --tmpfs /tmp \
    --tmpfs /app/data:rw,uid=10039,gid=10039,mode=0700 \
    --memory 256m \
    "$BACKEND_IMAGE"

READY=0

for i in $(seq 1 30); do
    if docker exec "$BACKEND" python -c \
        "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/api/health', timeout=2)" \
        >/dev/null 2>&1; then
        READY=1
        break
    fi

    sleep 2
done

test "$READY" -eq 1

docker run -d \
    --name "$PROXY" \
    --network "$NETWORK" \
    --read-only \
    --cap-drop ALL \
    --security-opt no-new-privileges:true \
    --tmpfs /tmp \
    --memory 128m \
    "$PROXY_IMAGE"

READY=0

for i in $(seq 1 20); do
    if docker exec "$BACKEND" python -c \
        "import urllib.request; urllib.request.urlopen('http://$PROXY:8080/api/health', timeout=2)" \
        >/dev/null 2>&1; then
        READY=1
        break
    fi

    sleep 2
done

test "$READY" -eq 1

echo "===== VERIFY HARDENED HTML REFLECTION ====="

docker exec -i \
    -e TEST_HOST="$PROXY" \
    "$BACKEND" python - <<'PY'
import os
import urllib.request

base = "http://" + os.environ["TEST_HOST"] + ":8080"

marker = "OPSRESOLVE_REFLECTION_TEST_289"

with urllib.request.urlopen(
    base + "/", timeout=10
) as response:
    original = response.read()

with urllib.request.urlopen(
    base + "/?title=" + marker,
    timeout=10
) as response:
    tested = response.read()

assert marker.encode() not in tested
assert original == tested

print("PASS: Hardened HTML reflection test")
PY

echo "===== OWASP ZAP PASSIVE SCAN ====="

ZAP_EXIT=0

docker run --rm \
    --network "$NETWORK" \
    --memory 1200m \
    --cpus 1.5 \
    --user "$(id -u):$(id -g)" \
    --workdir /zap/wrk \
    --env HOME=/tmp \
    --env JAVA_TOOL_OPTIONS=-Duser.home=/tmp \
    -v "$PWD/reports:/zap/wrk:rw" \
    "$ZAP" \
    zap-baseline.py \
    -t "http://$PROXY:8080" \
    -m 1 \
    -r "$PREFIX.html" \
    -J "$PREFIX.json" \
    -T 5 || ZAP_EXIT=$?

echo "ZAP scanner exit: $ZAP_EXIT"

test -s "reports/$PREFIX.json"
test -s "reports/$PREFIX.html"

python3 scripts/evaluate-dast.py \
    "reports/$PREFIX.json" \
    "$PROXY" \
    "$ZAP_EXIT"
