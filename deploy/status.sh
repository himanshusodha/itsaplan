#!/usr/bin/env bash
cd "$(dirname "$0")"
echo "version: $(cat .version 2>/dev/null)  previous: $(cat .previous 2>/dev/null)"
docker compose -f docker-compose.yml -f docker-compose.override.yml --env-file .env ps
