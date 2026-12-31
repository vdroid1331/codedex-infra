#!/bin/sh
# Lints or tests every repository: scripts/unit.sh lint|test [folder]
# The tests get their own empty MongoDB and Redis, which are gone when they are stopped.
set -eu
what=${1:?lint or test}
only=${2:-}
parent=$(cd "$(dirname "$0")/../.." && pwd)

if [ -n "$only" ] && [ ! -f "$parent/$only/package.json" ]; then
    echo "There is no $only"
    exit 1
fi

mongo=
redis=
finish() {
    [ -z "$mongo" ] || docker stop "$mongo" > /dev/null
    [ -z "$redis" ] || docker stop "$redis" > /dev/null
}
trap finish EXIT
trap 'exit 1' INT TERM

port() {
    docker port "$1" "$2" | head -n 1 | sed 's/.*://'
}

if [ "$what" = test ]; then
    mongo=$(docker run --rm --detach --publish 127.0.0.1::27017 mongo:8.0)
    redis=$(docker run --rm --detach --publish 127.0.0.1::6379 redis:8-alpine)
    tries=0
    until docker exec "$mongo" mongosh --quiet --eval 'db.version()' > /dev/null 2>&1; do
        tries=$((tries + 1))
        [ "$tries" -lt 60 ] || { echo "MongoDB does not start"; exit 1; }
        sleep 1
    done
    mongo_port=$(port "$mongo" 27017)
    TEST_REDIS_PORT=$(port "$redis" 6379)
    export TEST_REDIS_PORT
fi

failed=
for folder in codedex-shared codedex-auth-service code-dex-problem-service codedex-submission-service \
    code-dex-evaluator-service codedex-socket-service codedex-ai-service CodeDexFrontend codedex-infra/mock-payments; do
    [ -z "$only" ] || [ "$only" = "$folder" ] || continue
    [ -f "$parent/$folder/package.json" ] || continue
    cd "$parent/$folder"
    grep -q "\"$what\":" package.json || continue
    # The test payments have no packages to install
    if grep -q 'ependencies"' package.json && [ ! -d node_modules ]; then
        echo "Installing the packages of $folder"
        npm ci --silent
    fi
    if [ "$what" = test ]; then
        TEST_DB_URL="mongodb://127.0.0.1:$mongo_port/$(echo "$folder" | tr '/-' '__')_test"
        export TEST_DB_URL
    fi
    if output=$(npm run --silent "$what" 2>&1); then
        echo "ok   $folder"
    else
        printf '%s\n' "$output"
        echo "FAIL $folder"
        failed="$failed $folder"
    fi
done
[ -z "$failed" ] || { echo "Failed:$failed"; exit 1; }
