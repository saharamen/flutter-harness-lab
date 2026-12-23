#!/usr/bin/env bash
# 自動修正の差分が、許可した範囲に収まっているか確かめる。
# 使い方: tool/check_fix_policy.sh <base> <head>
set -euo pipefail

base=$(git merge-base "$1" "$2")
head=$2
status=0
reject() {
  echo "拒否: $1"
  status=1
}
diff() { git -c core.quotePath=false diff --no-renames --no-ext-diff "$@"; }

outside=$(diff --name-only "$base" "$head" -- . ':(exclude)lib' ':(exclude)test')
[[ -z $outside ]] || reject "lib/とtest/以外は変更できません: $outside"

special=$(diff --raw "$base" "$head" | awk '$2 ~ /^(120000|160000)$/')
[[ -z $special ]] || reject 'シンボリックリンクとサブモジュールは追加できません'

[[ -n $(diff --name-only "$base" "$head" -- lib) ]] || reject 'lib/の修正がありません'

# 行の追加だけでも既存のテストを無効にできるため、新しいテストファイルだけを許可する。
touched=$(diff --name-only --diff-filter=a "$base" "$head" -- test)
[[ -z $touched ]] || reject "既存のテストファイルは変更できません。新しいファイルに追加してください: $touched"

other=$(diff --name-only --diff-filter=A "$base" "$head" -- test | grep -Ev '_test\.dart$' || true)
[[ -z $other ]] || reject "test/に追加できるのは*_test.dartだけです: $other"

added=$(diff --unified=0 --diff-filter=A "$base" "$head" -- test | grep -E '^\+' | grep -Ev '^\+\+\+ ' || true)
grep -Eq '(test|testWidgets)\(' <<<"$added" || reject '不具合を再現するテストを追加してください'
if grep -Eq '@Skip|markTestSkipped|skip[[:space:]]*:' <<<"$added"; then
  reject 'テストのskipは追加できません'
fi

[[ $status -eq 0 ]] && echo 'ポリシーを満たしています'
exit "$status"
