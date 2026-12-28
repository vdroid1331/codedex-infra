#!/bin/sh
# Clones the other repositories next to this one and makes a .env.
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

clone code-dex-problem-service
clone codedex-submission-service
clone code-dex-evaluator-service
clone codedex-socket-server codedex-socket-service
clone CodeDexFrontend

# Mounted by docker-compose.yml. If it were missing, Docker would make it, owned by root on Linux.
mkdir -p "$parent/code-dex-problem-service/data"

if [ -f "$here/.env" ]; then
    echo ".env is already there"
else
    key=$(openssl rand -hex 24)
    (umask 077 && sed "s/^INTERNAL_API_KEY=.*/INTERNAL_API_KEY=$key/" "$here/.env.example" > "$here/.env")
    echo "Made .env with a new key"
fi

echo
echo "Ready. Start CodeDex with: docker compose up --build"
