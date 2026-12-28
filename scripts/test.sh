#!/bin/sh
# Tests the running system from outside: docker compose up --build --wait
set -eu
cd "$(dirname "$0")/.."

base="http://localhost:$(docker compose port gateway 8080 | sed 's/.*://')"

expect() {
    status=$(curl -s -o /dev/null -w '%{http_code}' "$base$2")
    if [ "$status" != "$1" ]; then
        echo "FAIL $2: $status instead of $1"
        exit 1
    fi
    echo "ok   $2: $status"
}

echo "Gateway"
expect 200 /
expect 200 /problems/maximum-subarray
expect 200 /api/v1/problems/maximum-subarray
expect 404 /api/v1/problems/no-such-problem
expect 404 /internal/problems/1
expect 404 /api/v1/nothing
expect 404 /api/v1/runs/00000000-0000-0000-0000-000000000000
expect 200 "/socket.io/?EIO=4&transport=polling"

echo
echo "Verdicts of 29 programs"
docker compose exec -T submission node scripts/verdicts.js

echo
echo "Run"
docker compose exec -T submission node scripts/runs.js

echo
echo "Reference solutions of the seeded problems"
docker compose exec -T problem node scripts/checkSeed.js

echo
echo "Killing the evaluator while it judges"
id=$(docker compose exec -T submission node scripts/recovery.js start)
docker compose kill evaluator
docker compose start evaluator
docker compose exec -T submission node scripts/recovery.js check "$id"
