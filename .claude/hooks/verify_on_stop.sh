#!/usr/bin/env bash
# Stop: Dartの変更があるとき、検証に失敗したまま終わらせない。
set -uo pipefail

# やり直しは1回だけ。直せない失敗で終われなくなるのを防ぐ。
[[ $(jq -r '.stop_hook_active // false') == true ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[[ -n $(git status --porcelain -- lib test pubspec.yaml) ]] || exit 0

if ! output=$(bash -c "${HARNESS_VERIFY_CMD:-tool/verify.sh}" 2>&1); then
  {
    echo '検証に失敗しています。原因を直してから終えてください。直せない場合は、失敗の内容を利用者に報告してください。'
    tail -40 <<<"$output"
  } >&2
  exit 2
fi
