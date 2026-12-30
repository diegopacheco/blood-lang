#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cd "$ROOT"
require blood "Run ./scripts/setup.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

must_refuse() {
    local name="$1" reason="$2" output
    rm -rf "$work/src" "$work/c"
    mkdir "$work/src"
    cp package.blood "$work/"
    cp -R c "$work/c"
    cp src/c_words.blood src/counter.blood "$work/src/"
    cat src/main.blood "src/refused/$name.txt" > "$work/src/main.blood"
    if output="$(cd "$work" && blood check 2>&1)"; then
        echo "error: src/refused/$name.txt compiled, but it must not" >&2
        return 1
    fi
    if [[ "$output" != *"rejected $reason:"*"ffi_c.wrong"* ]]; then
        echo "error: src/refused/$name.txt failed for another reason" >&2
        echo "$output" >&2
        return 1
    fi
    echo "ok: refused $name ($reason)"
}

must_refuse forgotten_close linear_not_consumed
must_refuse use_after_close use_after_move
must_refuse closed_twice use_after_move
must_refuse top_outlives_counter live_view
must_refuse add_while_top_is_open live_view
must_refuse made_up_pointer privacy_violation
