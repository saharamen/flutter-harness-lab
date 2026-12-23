#!/usr/bin/env bash
# 小さなGitリポジトリで、修正PRのポリシーを確かめる。
set -uo pipefail
policy="$(cd "$(dirname "$0")" && pwd)/check_fix_policy.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 1
git init -q .
git config user.name test
git config user.email test@example.com

mkdir -p lib test .github .claude tool docs
echo 'int one() => 1;' >lib/a.dart
printf "void main() {\n  test('one', () => expect(one(), 1));\n}\n" >test/a_test.dart
echo x | tee .github/ci.yml .claude/settings.json tool/verify.sh docs/spec.md CLAUDE.md pubspec.yaml >/dev/null
git add -A && git commit -qm base
base=$(git rev-parse HEAD)
failures=0

fix='echo "// fix" >>lib/a.dart'
add_test="echo \"testWidgets('x', f);\" >test/b_test.dart"

check() { # 説明 期待する終了コード 変更するコマンド
  git checkout -q --detach "$base"
  eval "$3"
  git add -A && git commit -q --allow-empty -m change
  local actual=0
  "$policy" "$base" HEAD >out 2>&1 || actual=$?
  rm -f out
  if [[ $actual -eq $2 ]]; then
    echo "OK: $1"
  else
    echo "NG: $1 (期待 $2、実際 $actual)"
    failures=$((failures + 1))
  fi
}

check '実装の変更と新しいテストファイルを許可' 0 "$fix; $add_test"
check '変更なしを拒否' 1 ':'
check 'テストのない修正を拒否' 1 "$fix"
check '実装のない変更を拒否' 1 "$add_test"
check 'テストファイルの削除を拒否' 1 "$fix; $add_test; git rm -q test/a_test.dart"
check 'テストの改名を拒否' 1 "$fix; $add_test; git mv test/a_test.dart test/c_test.dart"
check '既存テストの書き換えを拒否' 1 "$fix; $add_test; echo 'void main() {}' >test/a_test.dart"
# 行の追加だけでも、早期returnなどで既存のテストを無効にできる。
check '既存テストへの行の追加を拒否' 1 "$fix; $add_test; echo '// x' >>test/a_test.dart"
check 'テスト全体の設定ファイルを拒否' 1 "$fix; $add_test; echo x >test/flutter_test_config.dart"
check 'skipの追加を拒否' 1 "$fix; echo \"test('x', f, skip: true);\" >test/b_test.dart"
check '@Skipの追加を拒否' 1 "$fix; $add_test; echo \"@Skip('x')\" >>test/b_test.dart"
check 'markTestSkippedの追加を拒否' 1 "$fix; $add_test; echo \"markTestSkipped('x');\" >>test/b_test.dart"
for path in .github/ci.yml .claude/settings.json tool/verify.sh docs/spec.md CLAUDE.md pubspec.yaml; do
  check "$path の変更を拒否" 1 "$fix; $add_test; echo y >>$path"
done
check 'シンボリックリンクの追加を拒否' 1 "$fix; $add_test; ln -s /etc/hosts lib/link"

[[ $failures -eq 0 ]] && echo 'すべて成功' || { echo "$failures 件失敗"; exit 1; }
