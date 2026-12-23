#!/usr/bin/env bash
# わざと入れたバグを、テストが検出できるか確かめる。
# 作業中のファイルは触らず、現在の内容を一時フォルダに写して試す。
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

run_lab() { # 名前 → $work/名前.result に caught / escaped / error
  local name=$1 dir="$work/$1"
  mkdir "$dir"
  cp -R "$root/lib" "$root/test" "$root/pubspec.yaml" "$root/pubspec.lock" \
    "$root/analysis_options.yaml" "$dir"
  if ! (cd "$dir" && patch -s -p1 <"$root/labs/bugs/$name.patch" &&
    flutter pub get --offline && flutter analyze) >"$work/$name.log" 2>&1; then
    # 当たらないパッチや、解析に失敗するコードを「検出できた」と数えない。
    echo error >"$work/$name.result"
  elif (cd "$dir" && flutter test --no-pub) >"$work/$name.log" 2>&1; then
    echo escaped >"$work/$name.result"
  else
    echo caught >"$work/$name.result"
  fi
}

while read -r name _; do run_lab "$name" & done <"$root/labs/bugs/expected.txt"
wait

status=0
while read -r name expected; do
  actual=$(cat "$work/$name.result")
  if [[ $actual == "$expected" ]]; then
    echo "OK: $name → $actual"
  else
    echo "NG: $name → $actual (期待: $expected)"
    tail -20 "$work/$name.log"
    status=1
  fi
done <"$root/labs/bugs/expected.txt"
exit "$status"
