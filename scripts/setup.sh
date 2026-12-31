#!/bin/sh
# Clones the other repositories next to this one and makes a .env with new keys.
# Leaves everything that is already there alone, so it is safe to run again.
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
parent=$(dirname "$here")

clone() {
    folder=${2:-$1}
    if [ -d "$parent/$folder" ]; then
        echo "$folder is already there"
    else
        git clone "https://github.com/vdroid1331/$1.git" "$parent/$folder"
    fi
}

clone codedex-auth-service
clone code-dex-problem-service
clone codedex-submission-service
clone code-dex-evaluator-service
clone codedex-socket-server codedex-socket-service
clone codedex-ai-service
clone CodeDexFrontend

# Mounted by docker-compose.yml. If it were missing, Docker would make it, owned by root on Linux.
mkdir -p "$parent/code-dex-problem-service/data"

# So that "make" also works in the folder above
if [ ! -e "$parent/Makefile" ]; then
    echo "include $(basename "$here")/Makefile" > "$parent/Makefile"
    echo "Made ../Makefile: run make to see all commands"
fi

if [ -f "$here/.env" ]; then
    echo ".env is already there"
else
    (umask 077 && cp "$here/.env.example" "$here/.env")
    echo "Made .env"
fi

# Fills in a key, unless there is one
add_key() {
    grep -q "^$1=." "$here/.env" && return
    # Not with sed -i, which differs between Linux and macOS. The file keeps its permissions.
    filled=$(awk -v name="$1" -v value="$2" '
        index($0, name "=") == 1 { print name "=" value; found = 1; next }
        { print }
        END { if (!found) print name "=" value }' "$here/.env")
    printf '%s\n' "$filled" > "$here/.env"
    echo "Added a new $1 to .env"
}
add_key INTERNAL_API_KEY "$(openssl rand -hex 24)"
add_key AUTH_SECRET "$(openssl rand -hex 32)"
add_key PAYMENT_KEY "$(openssl rand -hex 24)"
add_key PAYMENT_WEBHOOK_SECRET "$(openssl rand -hex 24)"

echo
echo "Ready. Start CodeDex with: make up"
