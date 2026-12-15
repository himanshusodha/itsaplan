#!/usr/bin/env bash
# Usage: publish.sh <version|latest>   e.g.  publish.sh 1.16.0
# Downloads that release's compose file from REPO, pulls its images, restarts
# the stack and checks it is healthy. On failure it puts the previous version back.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
. ./release.env
want="${1:?usage: publish.sh <version|latest>}"
if [ "$want" = latest ]; then
  want=$(git ls-remote --tags "https://github.com/$REPO.git" 'refs/tags/v*' | awk '{print $2}' \
    | sed 's#refs/tags/v##' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
fi
[[ "$want" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad version: $want" >&2; exit 2; }
prev=$(cat .version 2>/dev/null || echo "")
echo "publishing $want (current: ${prev:-none})"
curl -fsSL "https://raw.githubusercontent.com/$REPO/v$want/docker-compose.yml" -o docker-compose.next.yml
dc() { docker compose -f docker-compose.yml -f docker-compose.override.yml --env-file .env "$@"; }
cp -f docker-compose.next.yml docker-compose.yml.new
[ -f docker-compose.yml ] && cp -f docker-compose.yml "docker-compose.yml.$prev" || true
mv -f docker-compose.yml.new docker-compose.yml; rm -f docker-compose.next.yml
sed -i '/^VERSION=/d' .env && echo "VERSION=$want" >> .env
sed -i '/^WEB_IMAGE=/d' .env   # an upstream publish means the stock web image
if ! dc pull --quiet || ! dc up -d --remove-orphans; then ok=0; else ok=1; fi
if [ "$ok" = 1 ]; then
  for i in $(seq 1 40); do
    if curl -fsS -o /dev/null http://127.0.0.1:13101/login && curl -fsS -o /dev/null http://127.0.0.1:13100/; then
      echo "$want" > .version; [ -n "$prev" ] && echo "$prev" > .previous
      echo "OK: $want is up"; exit 0
    fi
    sleep 5
  done
fi
echo "FAILED to become healthy; restoring ${prev:-nothing}" >&2
if [ -n "$prev" ]; then
  cp -f "docker-compose.yml.$prev" docker-compose.yml
  sed -i '/^VERSION=/d' .env && echo "VERSION=$prev" >> .env
  dc up -d --remove-orphans || true
fi
exit 1
