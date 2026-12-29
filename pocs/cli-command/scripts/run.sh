#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

[ -x bin/app ] || ./scripts/build.sh
[ $# -gt 0 ] || set -- --ignore-case -n 2 Blood is fast blood is safe
exec ./bin/app "$@"
