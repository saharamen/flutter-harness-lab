#!/usr/bin/env bash
# PostToolUse(Edit|Write): 編集したDartファイルを整形する。
set -uo pipefail

path=$(jq -r '.tool_input.file_path // empty')
[[ $path == *.dart && -f $path ]] || exit 0

if ! output=$(dart format "$path" 2>&1); then
  echo "整形できませんでした。構文エラーを直してください: $output" >&2
  exit 2
fi
