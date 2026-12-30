#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[ -x "$APP" ] || "$ROOT/scripts/build-all.sh"
work="$(mktemp -d)"
pid=""
finish() {
    if [ -n "$pid" ]; then
        kill "$pid" 2> /dev/null || true
        wait "$pid" 2> /dev/null || true
    fi
    rm -rf "$work"
}
trap finish EXIT

wait_for() {
    local what="$1"
    shift
    for _ in $(seq 1 15); do
        if "$@" 2> /dev/null; then
            echo "ok: $what"
            return 0
        fi
        sleep 1
    done
    echo "error: $what did not happen" >&2
    cat "$work/log" >&2
    return 1
}

is_gone() { [ ! -e "$1" ]; }

mkdir "$work/docs"
echo "# First" > "$work/docs/index.md"
"$APP" watch "$work/docs" "$work/site" > "$work/log" 2>&1 &
pid=$!
wait_for "the first build" grep -q "First" "$work/site/index.html"
wait_for "the watcher" grep -q "watching" "$work/log"
version="$(cat "$work/site/.live-docs.js")"
echo "# Second" > "$work/docs/index.md"
wait_for "a save changes the page" grep -q "Second" "$work/site/index.html"
has_new_version() { [ "$(cat "$work/site/.live-docs.js")" != "$version" ]; }
wait_for "open pages are told to reload" has_new_version
mkdir "$work/docs/guide"
echo "# Deep" > "$work/docs/guide/deep.md"
wait_for "a page in a new folder is built" grep -q "Deep" "$work/site/guide/deep.html"
rm "$work/docs/guide/deep.md"
wait_for "a deleted page leaves the site" is_gone "$work/site/guide/deep.html"
kill -0 "$pid"
echo "ok: still watching after every change"
