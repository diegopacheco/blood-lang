#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cd "$ROOT"
require blood "Install it from https://blood-lang.org"
require clang "Blood needs Clang 16 or newer"
require sqlite3 "sql-console.sh needs it"
[ ! -f package.lock ] || blood pkg fetch
blood check
