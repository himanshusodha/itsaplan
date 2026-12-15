#!/usr/bin/env bash
# Go back to the version before the last publish. Images only: database
# migrations are not undone (the migrate step keeps a dump in the db-backups volume).
set -euo pipefail
cd "$(dirname "$0")"
prev=$(cat .previous 2>/dev/null) || { echo "no previous version recorded" >&2; exit 1; }
exec ./publish.sh "$prev"
