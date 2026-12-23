#!/usr/bin/env bash
# 人・hook・CIが共用する検証の入口。静的解析とテストは並列に実行する。
set -uo pipefail
cd "$(dirname "$0")/.."

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

dart format --output=none --set-exit-if-changed lib test >"$logs/format" 2>&1 &
format_pid=$!
flutter analyze >"$logs/analyze" 2>&1 &
analyze_pid=$!
flutter test --reporter expanded >"$logs/test" 2>&1 &
test_pid=$!

status=0
report() {
  if wait "$2"; then
    echo "OK: $1"
  else
    status=1
    echo "NG: $1"
    tail -40 "$logs/$1"
  fi
}
report format "$format_pid"
report analyze "$analyze_pid"
report test "$test_pid"
exit "$status"
