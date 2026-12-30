#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

page="$ROOT/data/site/index.html"
[ -f "$page" ] || "$ROOT/scripts/cli.sh" build docs data/site
case "$(uname)" in
    Darwin) open "$page" ;;
    *) xdg-open "$page" ;;
esac
