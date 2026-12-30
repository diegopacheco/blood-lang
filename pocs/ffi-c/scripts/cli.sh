#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[ -x "$APP" ] || "$ROOT/scripts/build-all.sh" >&2
cd "$ROOT"
exec "$APP" "$@"
