#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cd "$ROOT"
require blood "Run ./scripts/setup.sh"
exec blood test src/integration_tests.blood
