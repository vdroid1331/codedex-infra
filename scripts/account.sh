#!/bin/sh
# Makes an account the way a user does, with the link in the email: sh scripts/account.sh <address of the gateway>
set -eu
cd "$(dirname "$0")/.."
base=$1
mail="http://localhost:$(docker compose port mail 8025 | sed 's/.*://')"
name="check$(date +%s)"
cookies=$(mktemp)
trap 'rm -f "$cookies"' EXIT

fail() {
    echo "FAIL $1"
    exit 1
}
post() {
    curl -s -b "$cookies" -c "$cookies" -H 'content-type: application/json' -d "$2" "$base/api/v1/auth/$1"
}
# The value of a text field in JSON
field() {
    sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"
}

echo "An account, from the email to logging out"
user="{\"email\":\"$name@example.com\",\"username\":\"$name\",\"password\":\"only for this check\"}"
post register "$user" > /dev/null

tries=0
until link=$(curl -s "$mail/view/latest.txt?query=to:$name@example.com" | sed -n 's/.*verify-email#token=\([A-Za-z0-9_-]*\).*/\1/p') && [ -n "$link" ]; do
    tries=$((tries + 1))
    [ "$tries" -lt 20 ] || fail "no email arrived"
    sleep 0.5
done
echo "ok   the email arrived"

post login "$user" | grep -q '"success":false' || fail "could log in before the address was confirmed"
post verify-email "{\"token\":\"$link\"}" | grep -q '"success":true' || fail "the link does not work"
[ -n "$(post login "$user" | field accessToken)" ] || fail "could not log in"
token=$(curl -s -X POST -b "$cookies" -c "$cookies" "$base/api/v1/auth/refresh" | field accessToken)
me=$(curl -s -H "authorization: Bearer $token" "$base/api/v1/auth/me" | field username)
[ "$me" = "$name" ] || fail "/me answers $me"
echo "ok   confirmed, logged in and got a new token"

curl -s -X POST -b "$cookies" -c "$cookies" "$base/api/v1/auth/logout" > /dev/null
status=$(curl -s -o /dev/null -w '%{http_code}' -H "authorization: Bearer $token" "$base/api/v1/auth/me")
[ "$status" = 401 ] || fail "the token still works after logging out: $status"
echo "ok   logged out"
