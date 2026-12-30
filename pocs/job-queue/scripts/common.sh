#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/bin/app"
export PATH="$HOME/.blood/bin:$PATH"

require() {
    local tool="$1" fix="$2"
    if ! command -v "$tool" > /dev/null; then
        echo "error: $tool is missing. $fix" >&2
        exit 1
    fi
}
