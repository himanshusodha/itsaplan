#!/usr/bin/env bash
# Run from the repo root on a laptop:  deploy/deploy-web.sh
# Sends the current source to the server and builds + swaps the web container.
set -euo pipefail
cd "$(dirname "$0")/.."
HOST="${DEPLOY_HOST:-staythic}"
tag="local-$(date -u +%Y%m%dT%H%M%SZ)$(git rev-parse --short HEAD 2>/dev/null | sed 's/^/-/' || true)"
tar --exclude=node_modules --exclude=.git --exclude=.next --exclude=.env --exclude='.env.*' --exclude=.turbo -czf /tmp/itsaplan-src.tgz .
ssh -o BatchMode=yes "$HOST" 'rm -rf /opt/itsaplan/src && mkdir -p /opt/itsaplan/src'
scp -q /tmp/itsaplan-src.tgz "$HOST":/opt/itsaplan/src.tgz
ssh -o BatchMode=yes "$HOST" 'cd /opt/itsaplan && tar xzf src.tgz -C src && rm src.tgz'
ssh -o BatchMode=yes "$HOST" "/opt/itsaplan/publish-local.sh $tag"
