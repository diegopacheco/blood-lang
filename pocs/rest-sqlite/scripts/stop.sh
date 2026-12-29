#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="$PWD/bin/app"
pid_file=".run/app.pid"

is_running() {
    [ -f "$pid_file" ] && [ "$(ps -p "$(cat "$pid_file")" -o command= 2>/dev/null)" = "$app" ]
}

if ! is_running; then
    rm -f "$pid_file"
    echo "not running"
    exit 0
fi

pid="$(cat "$pid_file")"
kill -TERM "$pid"
for _ in $(seq 1 15); do
    if ! is_running; then
        rm -f "$pid_file"
        echo "stopped"
        exit 0
    fi
    sleep 1
done
echo "error: process $pid did not stop" >&2
exit 1
