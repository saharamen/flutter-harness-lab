#!/usr/bin/env bash
# レビュー用の差分をbuild/review.diffに書き出す。
# 使い方: tool/make_review_diff.sh [比較元(既定: main)]
# 未コミットの変更と、新しいファイルも含める。
set -euo pipefail
cd "$(dirname "$0")/.."

base=$(git merge-base "${1:-main}" HEAD)
index=$(mktemp)
trap 'rm -f "$index"' EXIT
cp "$(git rev-parse --git-path index)" "$index"

mkdir -p build
# 本物のステージを変えないよう、写しのindexに新しいファイルを加える。
GIT_INDEX_FILE="$index" git add -A
GIT_INDEX_FILE="$index" git diff --cached "$base" -- . ':(exclude)pubspec.lock' >build/review.diff

if [[ ! -s build/review.diff ]]; then
  echo '差分がありません。' >&2
  exit 1
fi
echo "build/review.diff ($(wc -l <build/review.diff | tr -d ' ')行)"
