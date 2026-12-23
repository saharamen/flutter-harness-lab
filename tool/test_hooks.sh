#!/usr/bin/env bash
# hookに入力例を渡し、終了コードを確かめる。
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
hooks="$root/.claude/hooks"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0

check() { # 説明 期待する終了コード hook 入力JSON
  local actual=0
  printf '%s' "$4" | "$hooks/$3" >"$work/out" 2>"$work/err" || actual=$?
  if [[ $actual -ne $2 ]]; then
    echo "NG: $1 (期待 $2、実際 $actual)"
    failures=$((failures + 1))
  elif [[ $2 -eq 2 && ! -s "$work/err" ]]; then
    echo "NG: $1 (理由が標準エラーに出ていない)"
    failures=$((failures + 1))
  else
    echo "OK: $1"
  fi
}
file() { jq -n --arg path "$1" '{tool_name: "Edit", tool_input: {file_path: $path}}'; }
bash_cmd() { jq -n --arg cmd "$1" '{tool_name: "Bash", tool_input: {command: $cmd}}'; }

check '.envの編集を拒否' 2 guard_files.sh "$(file "$root/.env")"
check '.env.localの編集を拒否' 2 guard_files.sh "$(file "$root/.env.local")"
check 'pubspec.lockの編集を拒否' 2 guard_files.sh "$(file "$root/pubspec.lock")"
check '.env.exampleの編集を許可' 0 guard_files.sh "$(file "$root/.env.example")"
check 'main.dartの編集を許可' 0 guard_files.sh "$(file "$root/lib/main.dart")"
check '読めない入力は拒否' 2 guard_files.sh '{broken'

check '強制pushを拒否' 2 guard_bash.sh "$(bash_cmd 'git push --force origin feature/x')"
check '-fのpushを拒否' 2 guard_bash.sh "$(bash_cmd 'git push -f')"
check 'mainへのpushを拒否' 2 guard_bash.sh "$(bash_cmd 'git push origin main')"
check 'HEAD:mainへのpushを拒否' 2 guard_bash.sh "$(bash_cmd 'git push origin HEAD:main')"
check '連結したmainへのpushを拒否' 2 guard_bash.sh "$(bash_cmd 'git add . && git push origin main')"
check 'reset --hardを拒否' 2 guard_bash.sh "$(bash_cmd 'git reset --hard HEAD~1')"
check '--no-verifyを拒否' 2 guard_bash.sh "$(bash_cmd 'git commit --no-verify -m x')"
check '作業ブランチのpushを許可' 0 guard_bash.sh "$(bash_cmd 'git push origin feature/x')"
check '名前にmainを含むブランチのpushを許可' 0 guard_bash.sh "$(bash_cmd 'git push origin feature/main-page')"
check 'push後の別コマンドのmainは無関係' 0 guard_bash.sh "$(bash_cmd 'git push origin feature/x && git log main')"
check 'テストの実行を許可' 0 guard_bash.sh "$(bash_cmd 'flutter test')"
check '読めない入力は拒否(Bash)' 2 guard_bash.sh '{broken'

# Stop hookは、小さなGitリポジトリの中で確かめる。
export CLAUDE_PROJECT_DIR="$work/repo"
git init -q "$CLAUDE_PROJECT_DIR"
export HARNESS_VERIFY_CMD='echo 検証失敗; false'
check 'Dartの変更がなければ検証しない' 0 verify_on_stop.sh '{"stop_hook_active": false}'
mkdir "$CLAUDE_PROJECT_DIR/lib"
echo 'void main() {}' >"$CLAUDE_PROJECT_DIR/lib/a.dart"
check '検証に失敗したら終了を止める' 2 verify_on_stop.sh '{"stop_hook_active": false}'
check '再試行後は終了を許す' 0 verify_on_stop.sh '{"stop_hook_active": true}'
HARNESS_VERIFY_CMD=true check '検証に成功したら終了を許す' 0 verify_on_stop.sh '{"stop_hook_active": false}'

unformatted="$work/a.dart"
echo 'void main(){}' >"$unformatted"
check 'Dartファイルを整形' 0 format_dart.sh "$(file "$unformatted")"
if ! grep -q 'main() {}' "$unformatted"; then
  echo 'NG: 整形されていない'
  failures=$((failures + 1))
fi
echo 'void main( {' >"$unformatted"
check '構文エラーを伝える' 2 format_dart.sh "$(file "$unformatted")"
check 'Dart以外は何もしない' 0 format_dart.sh "$(file "$root/README.md")"

[[ $failures -eq 0 ]] && echo 'すべて成功' || { echo "$failures 件失敗"; exit 1; }
