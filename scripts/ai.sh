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
# Waits if the gateway says that there were too many requests
call() {
    curl -s --retry 5 --retry-delay 3 -H "authorization: Bearer $token" ${2:+-H 'content-type: application/json' -d "$2"} "$base/api/v1/$1"
}
field() {
    sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"
}
fail() {
    echo "FAIL $1"
    exit 1
}
# Asks again until the answer has this text, 60 times or as often as the third argument says
wait_for() {
    tries=0
    until call "$1" | grep -q "$2"; do
        tries=$((tries + 1))
        [ "$tries" -lt "${3:-60}" ] || fail "$1 never had $2"
        sleep 0.5
    done
}

problem=$(call problems/maximum-subarray | sed -E 's/.*"_id":"([0-9a-f]{24})",("number":[0-9]+,)?"title".*/\1/')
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

call ai/feedback '{"kind":"draft","topic":"Neighbors in a list","difficulty":"easy"}' | grep -q '"success":false' || fail "a user got a draft of a problem"
nothing=000000000000000000000000
call ai/feedback "{\"kind\":\"match\",\"contestId\":\"$nothing\",\"matchId\":\"$nothing\"}" | grep -q '"success":false' || fail "a user got a comparison"

# The interviewer. The whole conversation and the feedback count as one request
interview=$(call interviews '{"kind":"coding","minutes":30,"count":1}' | sed 's/.*"data":{"id":"\([0-9a-f]*\)".*/\1/')
subject=$(call "interviews/$interview" | sed 's/.*"problemId":"\([0-9a-f]*\)".*/\1/')
say() {
    call ai/feedback "{\"kind\":\"interview\",\"interviewId\":\"$interview\",\"problemId\":\"$subject\",\"language\":\"PYTHON\",\"code\":\"# $now\",\"text\":\"$1\"}"
}
call ai/feedback "{\"kind\":\"hints\",\"problemId\":\"$subject\",\"language\":\"PYTHON\",\"code\":\"\"}" | grep -q 'while your interview is running' || fail "there were hints in an interview"
for text in "I would sort them first." "It takes n log n."; do
    message=$(say "$text" | field id)
    [ -n "$message" ] || fail "the interviewer did not listen"
    wait_for "ai/feedback/$message" '"status":"DONE"'
done
call "ai/interviews/$interview" | grep -q '"left":10' || fail "the messages were not counted"
call ai/allowance | grep -q '"left":3' || fail "an interview did not cost one request"
call ai/feedback "{\"kind\":\"rubric\",\"interviewId\":\"$interview\"}" | grep -q 'once the interview is over' || fail "there was feedback too early"
call "interviews/$interview/end" '{}' > /dev/null
say "One more thing" | grep -q 'interview is over' || fail "the interviewer went on"
rubric=$(call ai/feedback "{\"kind\":\"rubric\",\"interviewId\":\"$interview\"}" | field id)
wait_for "ai/feedback/$rubric" '"score":'
call ai/allowance | grep -q '"left":3' || fail "the feedback cost another request"
echo "ok   an interviewer asked questions, and gave feedback at the end"

# Only the owner of a story gets help with it
story=$(call stories "{\"title\":\"Late $now\",\"situation\":\"We were late.\"}" | field id)
coached=$(call ai/feedback "{\"kind\":\"story\",\"storyId\":\"$story\"}" | field id)
wait_for "ai/feedback/$coached" '"improvements":'
question=$(call problems/a-disagreement-at-work | sed -E 's/.*"_id":"([0-9a-f]{24})",("number":[0-9]+,)?"title".*/\1/')
answer=$(call attempts "{\"problemId\":\"$question\",\"answer\":{\"type\":\"written\",\"text\":\"We talked. $now\"}}" | field id)
coached=$(call ai/feedback "{\"kind\":\"answer\",\"attemptId\":\"$answer\"}" | field id)
wait_for "ai/feedback/$coached" '"improvements":'
user=$token
token=$(docker compose exec -T auth node dist/cli.js check-token user "other$now")
call ai/feedback "{\"kind\":\"story\",\"storyId\":\"$story\"}" | grep -q '"success":false' || fail "the AI read a story of somebody else"
token=$user
echo "ok   a story and a written answer got feedback"

# From the text: nothing has the same tag as this one
# Vectors come in batches of a few problems, every few seconds, and there are hundreds of problems
wait_for problems/turn-a-linked-list-around/similar '"slug":"tree-floor-by-floor"' 600
call problems/not-there/similar | grep -q '"success":false' || fail "something is similar to nothing"
echo "ok   similar problems are found by their text"

# What a setter gets. The outputs come from the solution, whatever the AI says
token=$(docker compose exec -T auth node dist/cli.js check-token setter "setter$now")
call ai/feedback "{\"kind\":\"tests\",\"problemId\":\"$problem\"}" | grep -q 'your own problems' || fail "a setter read a problem of somebody else"
draft=$(call ai/feedback '{"kind":"draft","topic":"Neighbors in a list","difficulty":"easy"}' | field id)
wait_for "ai/feedback/$draft" '"status":"DONE"'
own=$(call admin/problems "{\"title\":\"AI check $now\",\"draft\":{\"difficulty\":\"easy\",\"tags\":[],\"description\":\"Double it.\",\"editorial\":\"\",\"solution\":\"class Solution:\\n    def twice(self, n): return 2 * n\",\"signature\":{\"name\":\"twice\",\"params\":[{\"name\":\"n\",\"type\":\"int\"}],\"returns\":\"int\"}}}" | sed -n 's/.*"data":{"id":"\([0-9a-f]*\)".*/\1/p')
[ -n "$own" ] || fail "no problem was made"
ideas=$(call ai/feedback "{\"kind\":\"tests\",\"problemId\":\"$own\"}" | field id)
wait_for "ai/feedback/$ideas" '"status":"DONE"'
call "admin/problems/$own/tests/generate" '{"baseVersion":1,"language":"PYTHON","generators":[{"purpose":"Large","code":"test(10 ** 9)"},{"purpose":"Too large","code":"test(10 ** 10)"},{"purpose":"Endless","code":"while True: pass"}]}' > /dev/null
wait_for "admin/problems/$own" '"passed":1,"total":3'
call "admin/problems/$own/tests/0" | grep -q '"output":"2000000000"' || fail "the output is not from the solution"
call "problems/$own" | grep -q '"success":false' || fail "everyone can see a draft"
echo "ok   a draft and its tests were made, and are a secret"
token=$(docker compose exec -T auth node dist/cli.js check-token user "ai$now")

docker compose stop ai > /dev/null 2>&1
second=$(call submissions "{\"problemId\":\"$problem\",\"language\":\"PYTHON\",\"code\":\"class Solution:\\n    def maxSubArray(self, nums):\\n        return 1\"}" | field submissionId)
wait_for "submissions/$second" '"status":"WA"'
docker compose start ai > /dev/null 2>&1
echo "ok   judging works without the AI service"
