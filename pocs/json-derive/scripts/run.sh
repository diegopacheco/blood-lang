#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

[ -x bin/app ] || ./scripts/build.sh
exec ./bin/app "$@"
