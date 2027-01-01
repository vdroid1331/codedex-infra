#!/bin/sh
# Tests the running system from outside: docker compose up --build --wait
# Usage: test.sh [all]. Without "all", it only judges every 20th reference solution, which saves half an hour.
set -eu
cd "$(dirname "$0")/.."
what=${1:-some}

base="http://localhost:$(docker compose port gateway 8080 | sed 's/.*://')"

# An access token for a made-up user with this role
token() {
    docker compose exec -T auth node dist/cli.js check-token "$@"
}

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
expect 200 /api/v1/problems/the-average-of-the-bars
expect 404 /api/v1/problems/no-such-problem
expect 404 /internal/problems/1
expect 404 /api/v1/nothing
expect 401 /api/v1/auth/me
expect 401 /api/v1/notifications
expect 200 /api/v1/settings
expect 404 /api/v1/admin/nothing
expect 200 "/api/v1/problems/solved-counts/000000000000000000000000"
expect 200 "/api/v1/activity/000000000000000000000000"
expect 200 /api/v1/daily
expect 200 "/api/v1/lists?kind=curated"
expect 200 "/api/v1/loops?role=SDE%201"
expect 200 /api/v1/loops/sde-1
expect 404 /api/v1/loops/nothing
expect 200 /api/v1/posts
expect 200 /api/v1/posts/companies
expect 200 /api/v1/problems/tags/counts
expect 200 '/api/v1/activity/acceptance?problemIds=000000000000000000000000'
expect 400 '/api/v1/activity/acceptance?problemIds=x'
expect 200 "/api/v1/contests?list=past"
expect 404 /api/v1/contests/000000000000000000000000
expect 200 /api/v1/ratings
expect 200 /api/v1/problems/companies
expect 200 /api/v1/billing
expect 401 /api/v1/billing/orders
expect 401 /api/v1/interviews
expect 401 /api/v1/loop-runs
expect 401 /api/v1/attempts
expect 401 /api/v1/assessments
expect 200 '/api/v1/problems/tags/counts?kind=choice'
expect 404 /api/v1/ratings/000000000000000000000000
expect 404 /api/v1/lists/000000000000000000000000
expect 404 /api/v1/users/by-name/no-such-user
expect 401 /api/v1/runs/00000000-0000-0000-0000-000000000000
expect 401 /api/v1/project-runs/00000000-0000-0000-0000-000000000000
expect 200 "/socket.io/?EIO=4&transport=polling"

echo
sh scripts/account.sh "$base"

echo
sh scripts/permissions.sh "$base"

# An access token is only valid for 15 minutes, so each longer part gets its own
new_token() {
    CHECK_TOKEN=$(token user)
    export CHECK_TOKEN
}

echo
sh scripts/ai.sh "$base"

echo
echo "Programs with known verdicts"
new_token
docker compose exec -T -e CHECK_TOKEN submission node scripts/verdicts.js

echo
echo "Run"
new_token
docker compose exec -T -e CHECK_TOKEN submission node scripts/runs.js

echo
echo "Reference solutions of the seeded problems"
# Each run on GitHub takes other ones, so that all have their turn
shares="$((${GITHUB_RUN_NUMBER:-0} % 20 + 1))/20"
[ "$what" != all ] || shares="1/5 2/5 3/5 4/5 5/5"
wrong=
for share in $shares; do
    new_token
    docker compose exec -T -e CHECK_TOKEN problem node scripts/checkSeed.js "$share" || wrong="$wrong $share"
done
if [ "$wrong" ]; then echo "FAIL Reference solutions, in part$wrong"; exit 1; fi

echo
echo "Killing the evaluator while it judges"
new_token
id=$(docker compose exec -T -e CHECK_TOKEN submission node scripts/recovery.js start)
docker compose kill evaluator
docker compose start evaluator
docker compose exec -T -e CHECK_TOKEN submission node scripts/recovery.js check "$id"
