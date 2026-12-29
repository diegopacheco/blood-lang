#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
url="http://localhost:8081/tasks"
id=""
passed=0
total=0

started="$(./scripts/run.sh)"
echo "$started"

cleanup() {
    [ -z "$id" ] || curl -s -m 10 -o /dev/null -X DELETE "$url/$id" || true
    [[ "$started" == "already running"* ]] || ./scripts/stop.sh
}
trap cleanup EXIT

call() {
    local name="$1" expected="$2" method="$3" path="$4" data="${5:-}" answer status
    local args=(-s -m 10 -w '\n%{http_code}' -X "$method" "$url$path")
    [ -z "$data" ] || args+=(-H 'content-type: application/json' -d "$data")
    answer="$(curl "${args[@]}")"
    status="${answer##*$'\n'}"
    body="${answer%$'\n'*}"
    total=$((total + 1))

    printf '\n%s\n%s /tasks%s\n' "== $name" "$method" "$path"
    [ -z "$data" ] || { echo "request:"; jq . <<< "$data"; }
    [ -z "$body" ] || { echo "response:"; jq . <<< "$body"; }
    if [ "$status" = "$expected" ]; then
        passed=$((passed + 1))
        echo "PASS status $status"
    else
        echo "FAIL status $status, expected $expected"
    fi
}

call "create a task" 201 POST "" '{"title": "learn blood"}'
id="$(jq -r '.id // empty' <<< "$body")"
[ -n "$id" ] || { echo "error: the new task has no id" >&2; exit 1; }
call "list the tasks" 200 GET ""
call "get the task" 200 GET "/$id"
call "update the task" 200 PUT "/$id" '{"title": "learn blood", "done": true}'
call "read the update back" 200 GET "/$id"
[ "$(jq -r .done <<< "$body")" = "true" ] || { echo "error: the update was not saved" >&2; exit 1; }
call "refuse a blank title" 400 POST "" '{"title": "  "}'
call "delete the task" 204 DELETE "/$id"
call "the deleted task is gone" 404 GET "/$id"

printf '\n%s/%s passed\n' "$passed" "$total"
[ "$passed" -eq "$total" ]
