#!/bin/sh
# Looks for secrets in everything that git tracks, in all repositories next to this one.
# Only says where they are and never shows them. Also finds what is in an .env file here.
set -eu

parent=$(cd "$(dirname "$0")/../.." && pwd)
own=$(mktemp)
trap 'rm -f "$own"' EXIT

# The values of the .env files: keys by their name, and passwords in addresses. Short ones could be ordinary words
for env in "$parent"/*/.env; do
    [ -f "$env" ] || continue
    sed -nE "s/^[A-Z0-9_]*(KEY|SECRET|PASSWORD|TOKEN)=[\"']?([^\"']{12,})[\"']?\$/\\2/p; s/^[A-Z0-9_]*=[\"']?[a-z+]+:\\/\\/[^:\\/@]*:([^@]{8,})@.*\$/\\1/p" "$env" >> "$own"
done

address='mongodb\+srv://[^:/ ]+:[^@ ]+@[a-z0-9.-]+\.mongodb\.net'
known='AIza[0-9A-Za-z_-]{35}|gh[pousr]_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{40}|AKIA[0-9A-Z]{16}|(^|[^0-9A-Za-z])sk-(proj-)?[0-9A-Za-z_-]{32}|rzp_live_[0-9A-Za-z]{10}|-----BEGIN ([A-Z]+ )?PRIVATE KEY-----'

failed=
for folder in "$parent"/*/; do
    [ -e "$folder/.git" ] || continue
    name=$(basename "$folder")
    files=$(git -C "$folder" ls-files | grep -E '(^|/)\.env(\.|$)' | grep -v '\.example$' || true)
    # Explanations have cluster.example.mongodb.net or cluster0.example.mongodb.net
    lines=$({ git -C "$folder" grep -nIE "$address" | grep -vE '@cluster0?\.example\.' || true
        git -C "$folder" grep -nIE -e "$known" || true
        if [ -s "$own" ]; then git -C "$folder" grep -nIF -f "$own" || true; fi; } | cut -d: -f1,2 | sort -u)
    if [ -z "$files$lines" ]; then
        echo "ok   $name"
    else
        printf '%s\n' "$files" "$lines" | sed "/^\$/d; s|^|FAIL $name/|"
        failed=1
    fi
done
[ -z "$failed" ] || { echo "Take these out, and change every secret that was pushed"; exit 1; }
