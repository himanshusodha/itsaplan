#!/usr/bin/env bash
# Usage: publish-local.sh <tag>
# Builds the web image from the source in /opt/itsaplan/src (uploaded by the
# laptop-side deploy script) and swaps only the web container to it.
# Run ./publish.sh <version> to go back to the stock upstream web image.
set -euo pipefail
cd "$(dirname "$0")"
tag="${1:?usage: publish-local.sh <tag>}"
[[ "$tag" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "bad tag" >&2; exit 2; }
[ -f src/apps/web/Dockerfile ] || { echo "no source in ./src" >&2; exit 2; }
dc() { docker compose -f docker-compose.yml -f docker-compose.override.yml --env-file .env "$@"; }
prev=$(grep -E '^WEB_IMAGE=' .env | cut -d= -f2- || true)
echo "building itsaplan-web:$tag (current: ${prev:-stock upstream})"
docker build -f src/apps/web/Dockerfile -t "itsaplan-web:$tag" src
sed -i '/^WEB_IMAGE=/d' .env && echo "WEB_IMAGE=itsaplan-web:$tag" >> .env
dc up -d web
for i in $(seq 1 30); do
  if curl -fsS -o /dev/null http://127.0.0.1:13101/login; then
    echo "$tag" > .web-local; echo "OK: web is now itsaplan-web:$tag"; exit 0
  fi
  sleep 3
done
echo "web did not become healthy; restoring ${prev:-stock image}" >&2
sed -i '/^WEB_IMAGE=/d' .env; [ -n "$prev" ] && echo "WEB_IMAGE=$prev" >> .env
dc up -d web || true
exit 1
