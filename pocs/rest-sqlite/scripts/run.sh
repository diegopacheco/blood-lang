#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
app="$PWD/bin/app"
pid_file=".run/app.pid"

is_running() {
    [ -f "$pid_file" ] && [ "$(ps -p "$(cat "$pid_file")" -o command= 2>/dev/null)" = "$app" ]
}
log=".run/app.log"

if is_running; then
    echo "already running: $(cat "$log")"
    exit 0
fi

[ -x "$app" ] || ./scripts/build.sh
mkdir -p .run data
nohup "$app" > "$log" 2>&1 < /dev/null &
pid=$!
echo "$pid" > "$pid_file"

for _ in $(seq 1 15); do
    if grep "^listening on" "$log"; then exit 0; fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
done
echo "error: the server did not start" >&2
cat "$log" >&2
exit 1
