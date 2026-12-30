#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cd "$ROOT"
require blood "Run ./scripts/setup.sh"
PATH="/usr/bin:$PATH" exec blood test --asan src/memory_tests.blood
