#!/usr/bin/env bash
# PreToolUse(Edit|Write): 手で編集してはいけないファイルを守る。
set -uo pipefail

if ! path=$(jq -er '.tool_input.file_path' 2>/dev/null); then
  echo 'hookの入力を読めないため拒否しました。jqがあるか、hookの入力形式が変わっていないか確認してください。' >&2
  exit 2
fi

case "$(basename "$path")" in
  .env.example) ;;
  .env | .env.*)
    echo "$path は秘密情報を含むため編集できません。項目名だけを.env.exampleに書き、値の設定は利用者に依頼してください。" >&2
    exit 2
    ;;
  pubspec.lock)
    echo 'pubspec.lockは直接編集できません。pubspec.yamlを変更し、flutter pub getで更新してください。' >&2
    exit 2
    ;;
esac
