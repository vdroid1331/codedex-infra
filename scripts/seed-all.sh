#!/bin/sh
# Imports everything there is into the database of the app, in Docker or in Atlas:
# the problems of LeetCode and Deep-ML if their files are here, our own, all study plans, and the pictures.
# What is there already gets updated and keeps its id. Problems that were changed in the admin panel are left alone.
set -eu

infra=$(cd "$(dirname "$0")/.." && pwd)
problem=$(dirname "$infra")/code-dex-problem-service
compose() { docker compose --progress quiet --project-directory "$infra" "$@"; }
run() { compose run --rm --no-TTY problem node "$@" < /dev/null; }

# The scripts and the plans are part of the image
compose build --quiet problem
run scripts/status.js
printf '\nImport and update all of this? Type yes to go on: '
read -r answer
[ "$answer" = yes ] || { echo "Nothing was changed."; exit 1; }

# The plans name problems from everywhere, so our own problems come last: after them, all plans are updated
for file in leetcode ml; do
    if [ -f "$problem/data/$file.json" ]; then
        run scripts/leetcode/seed.js --file "data/$file.json" --update
    else
        echo "Left out data/$file.json, which isn't here. The README of the problem service says how to make it"
    fi
done
echo "Adding our own problems and all study plans. This takes a few minutes"
output=$(mktemp)
trap 'rm -f "$output"' EXIT
run scripts/seed.js > "$output" 2>&1 || { tail -20 "$output"; echo "FAIL The seeding stopped. Running it again goes on with the rest"; exit 1; }
grep -v '^Seeded "' "$output" || true # one line for each problem is too much

if [ -f "$problem/data/leetcode.json" ]; then
    [ -d "$problem/node_modules" ] || npm ci --silent --prefix "$problem"
    npm run --silent --prefix "$problem" images:leetcode
    compose restart problem # reads the list of pictures when it starts
fi
echo
run scripts/status.js
