#!/bin/sh
# AI feedback with made-up answers: sh scripts/ai.sh <address of the gateway>
# Only with AI_MOCK=true, so that a check never uses up the free limit of a real model.
set -eu
cd "$(dirname "$0")/.."
base=$1

echo "AI feedback"
if [ "$(docker compose exec -T ai printenv AI_MOCK || true)" != true ]; then
    echo "skipped, because AI_MOCK is not true"
    exit 0
fi

# A new user each time, because everyone only has a few requests a day. And new code, because a known question is free
now=$(date +%s)
token=$(docker compose exec -T auth node dist/cli.js check-token user "ai$now")
call() {
    curl -s -H "authorization: Bearer $token" ${2:+-H 'content-type: application/json' -d "$2"} "$base/api/v1/$1"
}
field() {
    sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"
}
fail() {
    echo "FAIL $1"
    exit 1
}
# Asks again until the answer has this text
wait_for() {
    tries=0
    until call "$1" | grep -q "$2"; do
        tries=$((tries + 1))
        [ "$tries" -lt 60 ] || fail "$1 never had $2"
        sleep 0.5
    done
}

problem=$(call problems/maximum-subarray | sed 's/.*"_id":"\([0-9a-f]\{24\}\)","title".*/\1/')
submission=$(call submissions "{\"problemId\":\"$problem\",\"language\":\"PYTHON\",\"code\":\"class Solution:\\n    def maxSubArray(self, nums):\\n        return 0  # $now\"}" | field submissionId)
wait_for "submissions/$submission" '"status":"WA"'

call ai/feedback "{\"kind\":\"review\",\"submissionId\":\"$submission\"}" | grep -q 'Only accepted code' || fail "reviewed code that failed"
feedback=$(call ai/feedback "{\"kind\":\"explain\",\"submissionId\":\"$submission\"}" | field id)
[ -n "$feedback" ] || fail "no feedback was started"
wait_for "ai/feedback/$feedback" '"status":"DONE"'
echo "ok   a wrong answer was explained"

call ai/allowance | grep -q '"left":4' || fail "the request was not counted"
call ai/feedback "{\"kind\":\"explain\",\"submissionId\":\"$submission\"}" | grep -q '"status":"DONE"' || fail "the same question was asked again"
call ai/allowance | grep -q '"left":4' || fail "the same question cost another request"
echo "ok   the same question is free the second time"

docker compose stop ai > /dev/null 2>&1
second=$(call submissions "{\"problemId\":\"$problem\",\"language\":\"PYTHON\",\"code\":\"class Solution:\\n    def maxSubArray(self, nums):\\n        return 1\"}" | field submissionId)
wait_for "submissions/$second" '"status":"WA"'
docker compose start ai > /dev/null 2>&1
echo "ok   judging works without the AI service"
