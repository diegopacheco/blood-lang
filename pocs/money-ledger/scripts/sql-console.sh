#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

database="$ROOT/data/ledger.db"
require sqlite3 "Install SQLite"
if [ ! -f "$database" ]; then
    echo "error: there is no database yet, run a command with ./scripts/cli.sh first" >&2
    exit 1
fi
exec sqlite3 "$database" "$@"
