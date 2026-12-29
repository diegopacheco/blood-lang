#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
export PATH="$HOME/.blood/bin:$PATH"

blood check
blood test
mkdir -p bin
blood build -o bin/app
