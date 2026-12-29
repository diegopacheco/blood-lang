#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="$PWD/bin/app"
pid_file=".run/app.pid"

is_running() {
    [ -f "$pid_file" ] && [ "$(ps -p "$(cat "$pid_file")" -o command= 2>/dev/null)" = "$app" ]
}

if is_running; then
    echo "error: the game is already running, stop it with ./scripts/stop.sh" >&2
    exit 1
fi

[ -x "$app" ] || ./scripts/build.sh
mkdir -p .run
echo $$ > "$pid_file"
exec "$app"
