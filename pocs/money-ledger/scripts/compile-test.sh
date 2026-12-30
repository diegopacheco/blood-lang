#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cd "$ROOT"
require blood "Run ./scripts/setup.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

must_refuse() {
    local name="$1" reason="$2" output
    rm -rf "$work/src"
    mkdir "$work/src"
    cp package.blood package.lock "$work/"
    cp src/main.blood src/ledger.blood src/money.blood "$work/src/"
    cat src/transfer.blood "src/refused/$name.txt" > "$work/src/transfer.blood"
    if output="$(cd "$work" && blood check 2>&1)"; then
        echo "error: src/refused/$name.txt compiled, but it must not" >&2
        return 1
    fi
    if [[ "$output" != *"rejected $reason:"*"(money_ledger.wrong)"* ]]; then
        echo "error: src/refused/$name.txt failed for another reason" >&2
        echo "$output" >&2
        return 1
    fi
    echo "ok: refused $name ($reason)"
}

must_refuse mixed_currencies type_mismatch
must_refuse wrong_payee_currency type_mismatch
must_refuse rate_backwards type_mismatch
must_refuse unchecked_input type_mismatch
must_refuse zero_amount contract_violation_static
must_refuse split_in_zero_parts contract_violation_static
must_refuse no_payee dot_call
