#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
export PATH="$HOME/.blood/bin:$PATH"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

must_refuse() {
    local name="$1" reason="$2" output
    mkdir -p "$work/src"
    cp package.blood "$work/"
    cat src/main.blood "refused/$name.txt" > "$work/src/main.blood"
    if output="$(cd "$work" && blood check 2>&1)"; then
        echo "error: refused/$name.txt compiled, but it must not"
        return 1
    fi
    if [[ "$output" != *"rejected $reason:"*"(refinement_calendar.wrong)"* ]]; then
        echo "error: refused/$name.txt failed for another reason"
        echo "$output"
        return 1
    fi
    echo "ok: refused $name ($reason)"
}

blood check
blood test
must_refuse month_zero contract_violation_static
must_refuse month_thirteen contract_violation_static
must_refuse unchecked_input type_mismatch
must_refuse half_checked_input type_mismatch
must_refuse next_without_wrap type_mismatch
must_refuse forgotten_december non_exhaustive_match
mkdir -p bin
blood build -o bin/app
