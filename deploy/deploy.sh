#!/usr/bin/env bash
#!/usr/bin/env bash
set -euo pipefail

sha="${1:-}"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid commit SHA"; exit 1; }

src="/srv/week5-incoming/$sha"
app="/opt/week5-chat"
nginx_file="/etc/nginx/sites-available/default"
service_file="/etc/systemd/system/week5-chat.service"
dropin_file="/etc/systemd/system/week5-chat.service.d/commit.conf"

for file in app.py requirements.txt templates/index.html config/nginx-week5.conf config/week5-chat.service config/commit.conf; do
    [[ -f "$src/$file" && ! -L "$src/$file" ]] || { echo "Missing $file"; exit 1; }
done

backup="$(mktemp -d)"
changed=0

finish() {
    result=$?
    trap - EXIT
    set +e

    if (( result != 0 && changed == 1 )); then
        echo "Deployment failed, restoring previous version"

        cp -a "$backup/app.py" "$app/app.py"
        cp -a "$backup/index.html" "$app/templates/index.html"
        cp -a "$backup/requirements.txt" /etc/week5-requirements.txt
        cp -a "$backup/commit.env" /etc/week5-commit.env
        cp -a "$backup/nginx" "$nginx_file"
        cp -a "$backup/service" "$service_file"
        cp -a "$backup/dropin" "$dropin_file"

        "$app/.venv/bin/python" -m pip install -r /etc/week5-requirements.txt
        systemctl daemon-reload
        nginx -t && systemctl reload nginx
        systemctl restart week5-chat
    fi

    rm -rf "$backup"
    exit "$result"
}
trap finish EXIT

cp -a "$app/app.py" "$backup/app.py"
cp -a "$app/templates/index.html" "$backup/index.html"
cp -a /etc/week5-requirements.txt "$backup/requirements.txt"
cp -a /etc/week5-commit.env "$backup/commit.env"
cp -a "$nginx_file" "$backup/nginx"
cp -a "$service_file" "$backup/service"
cp -a "$dropin_file" "$backup/dropin"

# Update only the Week 5 Nginx location.
python3 - "$nginx_file" "$src/config/nginx-week5.conf" "$backup/nginx.new" <<'PY'
import pathlib
import re
import sys

original = pathlib.Path(sys.argv[1]).read_text()
snippet = pathlib.Path(sys.argv[2]).read_text().strip()

matches = list(re.finditer(
    r"(?m)^([ \t]*)location\s+/viikko5/\s*\{",
    original
))

if len(matches) != 1 or not re.match(
    r"^location\s+/viikko5/\s*\{", snippet
):
    raise SystemExit("Week 5 Nginx location not found exactly once")

match = matches[0]
start = match.start()
pos = match.end()
depth = 1

while pos < len(original) and depth:
    if original[pos] == "{":
        depth += 1
    elif original[pos] == "}":
        depth -= 1
    pos += 1

if depth:
    raise SystemExit("Invalid Nginx location block")

indent = match.group(1)
replacement = "\n".join(
    indent + line for line in snippet.splitlines()
)

pathlib.Path(sys.argv[3]).write_text(
    original[:start] + replacement + original[pos:]
)
PY

changed=1

if ! cmp -s "$src/requirements.txt" /etc/week5-requirements.txt; then
    "$app/.venv/bin/python" -m pip install -r "$src/requirements.txt"
fi

install -o root -g week5chat -m 640 "$src/app.py" "$app/app.py"
install -o root -g week5chat -m 640 "$src/templates/index.html" "$app/templates/index.html"

install -o root -g root -m 644 \
    "$src/requirements.txt" /etc/week5-requirements.txt

install -o root -g root -m 644 "$backup/nginx.new" "$nginx_file"
install -o root -g root -m 644 "$src/config/week5-chat.service" "$service_file"
install -o root -g root -m 644 "$src/config/commit.conf" "$dropin_file"

printf 'GIT_SHA=%s\n' "$sha" > /etc/week5-commit.env
chown root:week5chat /etc/week5-commit.env
chmod 640 /etc/week5-commit.env

nginx -t
systemctl daemon-reload
systemctl reload nginx
systemctl restart week5-chat

for i in {1..15}; do
    running_sha="$(
        curl -fsS --max-time 5 http://127.0.0.1:5002/health 2>/dev/null |
        python3 -c 'import json,sys; print(json.load(sys.stdin)["commit"])' 2>/dev/null
    )" || running_sha=""

    if [[ "$running_sha" == "$sha" ]]; then
        echo "Deployment successful: $sha"
        exit 0
    fi

    sleep 2
done

echo "Health check failed"
exit 1
