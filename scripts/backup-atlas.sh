#!/bin/sh
# Saves everything in the clusters that .env names to backups/, which Git ignores. Never prints an address, as it has the password in it.
set -eu

infra=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$infra/backups"
umask 077
errors=$(mktemp)
trap 'rm -f "$errors"' EXIT

# Without the name of the database, so that all of them are saved. Several services can use the same cluster
addresses=$(for service in problem auth submission ai; do
    docker compose --project-directory "$infra" run --rm --no-deps --no-TTY "$service" node -e '
        const url = process.env.ATLAS_DB_URL;
        if(url.startsWith("mongodb+srv:")) console.log(url.replace(/^(\w+\+srv:\/\/[^/]+)(\/[^?]*)?/, "$1/"))' < /dev/null 2> /dev/null
done | sort -u)
[ -n "$addresses" ] || { echo "No database is in Atlas. For those in Docker, there is make backup"; exit 1; }

number=
for URI in $addresses; do
    export URI
    file="$infra/backups/atlas-$(date +%Y-%m-%d-%H%M%S)$number.gz"
    if docker run --rm --env URI mongo:8.0 sh -c 'mongodump --uri="$URI" --archive --gzip' > "$file" 2> "$errors" && gzip -t "$file"; then
        echo "Saved $file ($(du -h "$file" | cut -f1 | tr -d ' '))"
    else
        sed -E 's#://[^@ ]*@#://[hidden]@#g' "$errors" | grep -iE 'error|fail' || true
        rm -f "$file"
        echo "FAIL The backup did not work"
        exit 1
    fi
    number="-$((${number#-} + 1))"
done
