#!/usr/bin/env bash

#!/usr/bin/env bash
set -euo pipefail

sha="${1:-}"

if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
    echo "Invalid commit SHA"
    exit 1
fi

source_dir="/srv/week5-incoming/$sha"
app_dir="/opt/week5-chat"

for file in app.py requirements.txt templates/index.html; do
    if [[ ! -f "$source_dir/$file" || -L "$source_dir/$file" ]]; then
        echo "Missing or invalid file: $file"
        exit 1
    fi
done

cmp -s "$source_dir/requirements.txt" /etc/week5-requirements.txt || {
echo "Requirements changed - manual review required"
exit 1
}

backup=$(mktemp -d)
trap 'rm -rf "$backup"' EXIT

cp "$app_dir/app.py" "$backup/app.py"
cp "$app_dir/templates/index.html" "$backup/index.html"
cp /etc/week5-commit.env "$backup/commit.env"

install -o root -g week5chat -m 640 \
    "$source_dir/app.py" "$app_dir/app.py"

install -o root -g week5chat -m 640 \
    "$source_dir/templates/index.html" "$app_dir/templates/index.html"

printf 'GIT_SHA=%s\n' "$sha" > /etc/week5-commit.env
chown root:week5chat /etc/week5-commit.env
chmod 640 /etc/week5-commit.env

nginx -t
systemctl restart week5-chat

for i in {1..15}; do
    running_sha=$(
        curl -fsS --max-time 5 http://127.0.0.1:5002/health 2>/dev/null |
        python3 -c 'import json,sys; print(json.load(sys.stdin)["commit"])' 2>/dev/null
    ) || running_sha=""

    if [[ "$running_sha" == "$sha" ]]; then
        echo "Deployment successful: $sha"
        exit 0
    fi

    sleep 2
done

echo "Deployment failed. Restoring previous version."

install -o root -g week5chat -m 640 \
    "$backup/app.py" "$app_dir/app.py"

install -o root -g week5chat -m 640 \
    "$backup/index.html" "$app_dir/templates/index.html"

cp "$backup/commit.env" /etc/week5-commit.env
systemctl restart week5-chat

exit 1
