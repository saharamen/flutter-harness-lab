#!/usr/bin/env bash
# PreToolUse(Bash): うっかり実行すると困るgit操作を止める。
# 文字列の判定なので完全ではない。本当の境界はmainの保護に置く。
set -uo pipefail

if ! command=$(jq -er '.tool_input.command' 2>/dev/null); then
  echo 'hookの入力を読めないため拒否しました。jqがあるか、hookの入力形式が変わっていないか確認してください。' >&2
  exit 2
fi

deny() {
  echo "$1" >&2
  exit 2
}
matches() { grep -Eq -- "$1" <<<"$command"; }

# 「git」と、その直後のオプション(例: git -C dir)。
git='(^|[;&|(]|[[:space:]])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-;&|[:space:]][^[:space:]]*)?)*[[:space:]]+'
# 同じコマンドの範囲。; & | をまたがない。
args='[^;&|]*[[:space:]]'
end='([[:space:];&|)]|$)'

if matches "${git}push${args}(--force[^[:space:]]*|-f)${end}"; then
  deny '強制pushは他の人の変更を消すおそれがあるため禁止です。新しいコミットを積んで通常のpushをしてください。'
fi
if matches "${git}push${args}([^[:space:]]*:|\\+)?(refs/heads/)?main${end}"; then
  deny 'mainへの直接pushは禁止です。作業ブランチをpushし、PRを作ってください。'
fi
if matches "${git}reset${args}--hard${end}"; then
  deny 'git reset --hardは未保存の変更を消すため禁止です。git stashで退避するか、対象ファイルを利用者に確認してください。'
fi
if matches "${git}(commit|push)${args}--no-verify${end}"; then
  deny '--no-verifyは禁止です。失敗した検査の原因を直してください。'
fi
exit 0
