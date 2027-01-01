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

problem=$(curl -s "$base/api/v1/problems/maximum-subarray" | sed -E 's/.*"_id":"([0-9a-f]{24})",("number":[0-9]+,)?"title".*/\1/')
list=$(curl -s "$base/api/v1/lists?kind=curated" | sed 's/.*"id":"\([0-9a-f]\{24\}\)".*/\1/')
owner=$(token user owner)
submission=$(curl -s -H "authorization: Bearer $owner" -H 'content-type: application/json' \
    -d "{\"problemId\":\"$problem\",\"language\":\"PYTHON\",\"code\":\"class Solution: pass\"}" \
    "$base/api/v1/submissions" | sed 's/.*"submissionId":"\([0-9a-f]*\)".*/\1/')

user=$(token user)
setter=$(token setter)
moderator=$(token moderator)
admin=$(token admin)
super=$(token super-admin)

# try <method> <path> <body> <expected for: guest, user, setter, moderator, admin, super admin>
try() {
    printf 'ok   %-6s %-46s ' "$1" "$2"
    check guest "" "$4" "$1" "$2" "$3"
    check user "$user" "$5" "$1" "$2" "$3"
    check setter "$setter" "$6" "$1" "$2" "$3"
    check moderator "$moderator" "$7" "$1" "$2" "$3"
    check admin "$admin" "$8" "$1" "$2" "$3"
    check super-admin "$super" "$9" "$1" "$2" "$3"
    echo
}
echo "Permissions of: guest, user, setter, moderator, admin, super admin"
try POST submissions '{}'                                401 400 400 400 400 400
try GET  submissions ''                                  401 200 200 200 200 200
try GET  "submissions/$nothing" ''                       401 404 404 404 404 404
try GET  "submissions/$submission" ''                    401 404 404 200 200 200
try GET  "submissions/$submission/ranking" ''            401 404 404 200 200 200
try POST runs '{}'                                       401 400 400 400 400 400
try GET  'problems?progress=solved' ''                   401 200 200 200 200 200
try GET  'problems?bookmarked=true' ''                   401 200 200 200 200 200
try POST problems '{}'                                   404 404 404 404 404 404
try GET  daily ''                                        200 200 200 200 200 200
try GET  my-notes ''                                     401 200 200 200 200 200
try GET  "my-problems/$problem" ''                       401 200 200 200 200 200
try PUT  "my-problems/$problem/note" '{}'                401 400 400 400 400 400
try PUT  "my-problems/$problem/bookmark" '{}'            401 400 400 400 400 400
try GET  lists ''                                        200 200 200 200 200 200
try GET  'lists?kind=mine' ''                            401 200 200 200 200 200
try POST lists '{}'                                      401 400 400 400 400 400
try GET  "lists/$list" ''                                200 200 200 200 200 200
try PUT  "lists/$list" '{}'                              401 400 400 400 400 400
try PUT  "lists/$list/problems/$nothing" ''              401 403 403 403 404 404
try DELETE "lists/$nothing" ''                           401 404 404 404 404 404
try PUT  "lists/$list/curated" '{}'                      401 403 403 403 400 400
try PUT  "lists/$list/hidden" '{}'                       401 403 403 400 400 400

# Reports have to be about something that exists, so these change nothing
try GET  posts ''                                        200 200 200 200 200 200
try POST posts '{}'                                      401 400 400 400 400 400
try GET  "posts/$nothing" ''                             404 404 404 404 404 404
try PUT  "posts/$nothing" '{"title":"a","body":"b"}'     401 404 404 404 404 404
try DELETE "posts/$nothing" ''                           401 404 404 404 404 404
try PUT  "posts/$nothing/vote" '{"value":1}'             401 404 404 404 404 404
try POST "posts/$nothing/comments" '{"body":"a"}'        401 404 404 404 404 404
try POST "posts/$nothing/reports" '{"reason":"spam"}'    401 404 404 404 404 404
try PUT  "posts/$nothing/hidden" '{"isHidden":true}'     401 403 403 404 404 404
try GET  "comments/$nothing/replies" ''                  404 404 404 404 404 404
try DELETE "comments/$nothing" ''                        401 404 404 404 404 404
try PUT  "comments/$nothing/hidden" '{"isHidden":true}'  401 403 403 404 404 404
try GET  my-warnings ''                                  401 200 200 200 200 200
try GET  admin/reports ''                                401 403 403 200 200 200
try PUT  "admin/reports/$nothing" '{"decision":"hide"}'  401 403 403 404 404 404

# Only for real accounts, which these are not
try GET  notifications ''                                401 404 404 404 404 404
try GET  notifications/unread-count ''                   401 404 404 404 404 404
try PUT  "notifications/$nothing/read" ''                401 404 404 404 404 404
try PUT  notifications/read ''                           401 404 404 404 404 404
try GET  notifications/settings ''                       401 404 404 404 404 404
try PUT  notifications/settings '{}'                     401 404 404 404 404 404
try GET  coins ''                                        401 404 404 404 404 404
try GET  coins/entries ''                                401 404 404 404 404 404
try POST coins/visits ''                                 401 404 404 404 404 404
try POST coins/purchases '{}'                            401 404 404 404 404 404
try GET  billing/orders ''                               401 404 404 404 404 404
try GET  "billing/orders/$nothing" ''                    401 404 404 404 404 404
try POST billing/checkout '{}'                           401 404 404 404 404 404
try POST billing/webhooks/mock '{}'                      401 401 401 401 401 401

# With premium. Admins have it for free
try GET  'problems?company=Acme' ''                      401 403 403 403 200 200
try GET  "problems/$problem/companies" ''                401 403 403 403 200 200

# Everyone sees similar problems
try GET  "problems/$problem/similar" ''                  200 200 200 200 200 200
try GET  "problems/$nothing/similar" ''                  404 404 404 404 404 404

try GET  interviews ''                                   401 200 200 200 200 200
try GET  interviews/allowance ''                         401 200 200 200 200 200
try POST interviews '{}'                                 401 400 400 400 400 400
try GET  "interviews/$nothing" ''                        401 404 404 404 404 404
try POST "interviews/$nothing/end" ''                    401 404 404 404 404 404
try GET  attempts ''                                     401 200 200 200 200 200
try POST attempts '{}'                                   401 400 400 400 400 400
try GET  "attempts/$nothing" ''                          401 404 404 404 404 404
try POST "attempts/$nothing/reveal" ''                   401 404 404 404 404 404
try PUT  "attempts/$nothing/checklist" '{"ticked":[]}'   401 404 404 404 404 404
try GET  assessments ''                                  401 200 200 200 200 200
try POST assessments '{}'                                401 400 400 400 400 400
try GET  "assessments/$nothing" ''                       401 404 404 404 404 404
try POST "assessments/$nothing/end" ''                   401 404 404 404 404 404

try GET  stories ''                                      401 200 200 200 200 200
try POST stories '{}'                                    401 400 400 400 400 400
try GET  "stories/$nothing" ''                           401 404 404 404 404 404
try PUT  "stories/$nothing" '{"title":"x"}'              401 404 404 404 404 404
try DELETE "stories/$nothing" ''                         401 404 404 404 404 404

try GET  ai/allowance ''                                 401 200 200 200 200 200
try POST ai/feedback '{}'                                401 400 400 400 400 400
try GET  "ai/feedback/$nothing" ''                       401 404 404 404 404 404
try GET  "ai/interviews/$nothing" ''                     401 200 200 200 200 200
try GET  admin/ai ''                                     401 403 403 403 200 200

# Of a contest that doesn't exist
try GET  contests ''                                     200 200 200 200 200 200
try POST "contests/$nothing/registration" ''             401 404 404 404 404 404
try DELETE "contests/$nothing/registration" ''           401 404 404 404 404 404
try POST "contests/$nothing/virtual" ''                  401 404 404 404 404 404
try GET  "contests/$nothing/problems/$problem" ''        401 404 404 404 404 404
try GET  "contests/$nothing/standings" ''                404 404 404 404 404 404
try GET  admin/contests ''                               401 403 403 403 200 200
try POST admin/contests '{}'                             401 403 403 403 400 400
try GET  "admin/contests/$nothing" ''                    401 403 403 403 404 404
try PUT  "admin/contests/$nothing" '{}'                  401 403 403 403 400 400
try DELETE "admin/contests/$nothing" ''                  401 403 403 403 404 404
try PUT  "admin/contests/$nothing/published" '{}'        401 403 403 403 400 400
try POST "admin/contests/$nothing/announcements" '{}'    401 403 403 403 400 400
try GET  "admin/contests/$nothing/matches" ''            401 403 403 403 404 404
try PUT  "admin/contests/$nothing/matches/$nothing" '{}' 401 403 403 403 400 400
try POST "admin/contests/$nothing/ratings" ''            401 403 403 403 404 404

# A wrong version, an unknown id or an empty body, so that nothing is changed
try GET  admin/problems ''                               401 403 200 403 200 200
try POST admin/problems '{}'                             401 403 400 403 400 400
try POST admin/problems/driver-code '{}'               401 403 400 403 400 400
try POST admin/problems/import-questions '{}'            401 403 400 403 400 400
try POST "admin/problems/$problem/tests/generate" '{}'  401 403 400 403 400 400
try GET  "admin/problems/$problem" ''                    401 403 403 403 200 200
try GET  "admin/problems/$problem/tests/0" ''            401 403 403 403 200 200
try PUT  "admin/problems/$problem" '{}'                  401 403 400 403 400 400
try PUT  "admin/problems/$problem/status" '{"baseVersion":999999,"status":"archived"}' 401 403 403 403 409 409
try GET  admin/submissions ''                            401 403 403 200 200 200
try POST "admin/submissions/$nothing/rejudge" ''         401 403 403 403 404 404
try GET  admin/rejudges ''                               401 403 403 403 200 200
try POST admin/rejudges '{}'                             401 403 403 403 400 400
try GET  admin/stats ''                                  401 403 403 403 200 200
try GET  admin/queues ''                                 401 403 403 403 200 200
try POST admin/queues/nothing/pause ''                   401 403 403 403 404 404
try POST admin/queues/nothing/retry ''                   401 403 403 403 404 404
try GET  admin/users ''                                  401 403 403 200 200 200
try PUT  "users/$nothing/status" '{"status":"active"}'   401 403 403 404 404 404
try PUT  "users/$nothing/roles" '{"roles":["user"]}'     401 403 403 403 403 404
try DELETE "users/$nothing/sessions" ''                  401 403 403 404 404 404
try GET  admin/audit-logs ''                             401 403 403 403 200 200
try GET  'admin/audit-logs/export?from=nothing' ''       401 403 403 403 400 400
try PUT  admin/languages '{}'                            401 403 403 403 400 400
try PUT  admin/settings '{}'                             401 403 403 403 403 400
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
direct problem 3000 GET "/internal/problems/$problem/source"
direct problem 3000 GET "/internal/problems/$problem/versions/1/validation?language=PYTHON"
direct problem 3000 GET "/internal/problems/$problem/contest"
direct problem 3000 POST /internal/problems/publish-reserved
direct problem 3000 GET '/internal/embeddings/missing?model=x'
direct problem 3000 POST /internal/embeddings
direct problem 3000 POST /internal/problems/pick
direct problem 3000 POST /internal/questions/show
direct problem 3000 POST /internal/questions/check
direct problem 3000 POST /internal/questions/pick
direct auth 3004 POST /internal/audit-logs
direct submission 3001 GET "/internal/users/$nothing/progress"
direct submission 3001 GET "/internal/contests/$nothing/matches/$nothing"
direct problem 3000 GET "/internal/problems/$problem/public"
direct submission 3001 GET "/internal/users/$nothing/interviews/$nothing"
direct submission 3001 GET "/internal/users/$nothing/attempts/$nothing"
direct submission 3001 GET "/internal/users/$nothing/stories/$nothing"
direct submission 3001 GET "/internal/users/$nothing/help?problemId=$problem"
direct socket 3003 POST /sendPayload
exit $failed
