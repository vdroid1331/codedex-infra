#!/bin/sh
# Tries every role on every protected endpoint: sh scripts/permissions.sh <address of the gateway>
# An allowed request goes on to fail for another reason, such as an empty body, so nothing is changed.
set -eu
cd "$(dirname "$0")/.."
base=$1
nothing=000000000000000000000000
failed=0

token() {
    docker compose exec -T auth node dist/cli.js check-token "$@"
}

status() {
    method=$1 url=$2 token=$3 body=${4:-}
    curl -s -o /dev/null -w '%{http_code}' -X "$method" \
        ${token:+-H "authorization: Bearer $token"} ${body:+-H 'content-type: application/json' -d "$body"} "$url"
}

# check <who> <token> <expected status> <method> <path> [<body>]
check() {
    got=$(status "$4" "$base/api/v1/$5" "$2" "${6:-}")
    if [ "$got" = "$3" ]; then
        printf '%s ' "$got"
    else
        printf '\nFAIL %s: %s %s gives %s instead of %s\n' "$1" "$4" "$5" "$got" "$3"
        failed=1
    fi
}

problem=$(curl -s "$base/api/v1/problems/maximum-subarray" | sed 's/.*"_id":"\([0-9a-f]\{24\}\)","title".*/\1/')
owner=$(token user owner)
submission=$(curl -s -H "authorization: Bearer $owner" -H 'content-type: application/json' \
    -d "{\"problemId\":\"$problem\",\"language\":\"PYTHON\",\"code\":\"class Solution: pass\"}" \
    "$base/api/v1/submissions" | sed 's/.*"submissionId":"\([0-9a-f]*\)".*/\1/')

echo "Permissions: submit, run, own submission, someone else's, add, change and delete a problem, roles, suspend, history, filter by progress"
# check_role <who> <token> <a status for each of the endpoints>
check_role() {
    who=$1 t=$2
    printf 'ok   %-12s' "$who"
    check "$who" "$t" "$3" POST submissions '{}'
    check "$who" "$t" "$4" POST runs '{}'
    check "$who" "$t" "$5" GET "submissions/$nothing"
    check "$who" "$t" "$6" GET "submissions/$submission"
    check "$who" "$t" "$7" POST problems '{}'
    check "$who" "$t" "$8" PUT "problems/$problem" '{}'
    check "$who" "$t" "$9" DELETE "problems/$nothing"
    shift 9
    check "$who" "$t" "$1" PUT "users/$nothing/roles" '{"roles":["user"]}'
    check "$who" "$t" "$2" PUT "users/$nothing/status" '{"status":"active"}'
    check "$who" "$t" "$3" GET submissions
    check "$who" "$t" "$3" GET "problems?progress=solved"
    echo
}
#                                               submit run own other add change delete roles suspend history+progress
check_role guest       ""                       401 401 401 401 401 401 401 401 401 401
check_role user        "$(token user)"          400 400 404 404 403 403 403 403 403 200
check_role setter      "$(token setter)"        400 400 404 404 400 403 403 403 403 200
check_role moderator   "$(token moderator)"     400 400 404 200 403 403 403 403 404 200
check_role admin       "$(token admin)"         400 400 404 200 400 501 404 403 404 200
check_role super-admin "$(token super-admin)"   400 400 404 200 400 501 404 404 404 200
printf 'ok   %-12s' "the owner"
check owner "$owner" 200 GET "submissions/$submission"
echo

echo
echo "Internal endpoints, without the gateway and without a service token"
direct() {
    port=$(docker compose port "$1" "$2" | sed 's/.*://')
    got=$(status "$3" "http://localhost:$port$4" "$(token super-admin)")
    if [ "$got" = 401 ]; then echo "ok   $4: 401"; else echo "FAIL $4: $got instead of 401"; failed=1; fi
}
direct problem 3000 GET "/internal/problems/$problem"
direct problem 3000 GET "/internal/problems/$problem/judging"
direct submission 3001 GET "/internal/users/$nothing/progress"
direct socket 3003 POST /sendPayload
exit $failed
