# flutter-harness-lab Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Claude Codeのハーネスの作り方を、習慣トラッカー(Flutter Web)を題材に6章で学べるリポジトリを作る。

**Architecture:** アプリは domain(純粋なDart) / data / ui の3層。検証は`tool/verify.sh`に一本化し、人・hook・CIが共用する。教材は章ごとに積み、`lesson-N-start` / `lesson-N-done`タグで区切る。

**Tech Stack:** Flutter 3.44.1、Dart 3.12.1、shared_preferences、bash + jq、GitHub Actions、claude-code-action v1、GitHub Pages

**Spec:** `docs/superpowers/specs/2026-12-23-flutter-harness-lab-design.md`

## Global Constraints

- Flutter 3.44.1をローカルとCIで固定する
- 教材、画面、hookの拒否メッセージは日本語
- 個人情報と秘密情報をコミットしない
- 実測していない結果例を教材に載せない
- 自動マージはしない。定期実行は初期状態で無効
- タグの順序: 章の教材をコミット → `lesson-N-start` → 仕組みをコミット → `lesson-N-done`
- 「同名の習慣は登録できない」は`docs/spec.md`に書き、実装しない。意図的である旨は6章の教材だけに書く(設計書と本計画を除く)

## Review Focus

- 保存データが壊れている、または一部だけ不正 → 起動でき、正常な習慣は残る(Task 1)
- 月末・年末・夏時間をまたぐ連続日数 → 1日ずつ正しく遡る(Task 1。うるう日は4章の実験用に最初はテストを置かない)
- 全角空白だけの名前 → 登録されない(Task 1)
- アプリを開いたまま日付が変わる → タップ時点の日付で記録する(Task 2)
- 保存に失敗する → 画面が落ちず、失敗を知らせる(Task 2)

---

### Task 1: アプリの規則と保存

**Files:** Create `lib/domain/local_date.dart`, `lib/domain/habit.dart`, `lib/data/habit_store.dart`, `docs/spec.md`; Test `test/domain/local_date_test.dart`, `test/domain/habit_test.dart`, `test/data/habit_store_test.dart`

**Interfaces — Produces:**
- `LocalDate(int year, int month, int day)`, `LocalDate.fromDateTime(DateTime)`, `static LocalDate? tryParse(String)`, `LocalDate get previousDay`, `toString()` → `yyyy-MM-dd`、値の等価性
- `Habit({required String id, required String name, Set<LocalDate> doneDates})`、`bool isDoneOn(LocalDate)`、`Habit toggle(LocalDate)`、`int streak(LocalDate today)`、`static String? normalizeName(String)`(空ならnull)
- `abstract interface class HabitStore { Future<List<Habit>> load(); Future<void> save(List<Habit>); }`、`PrefsHabitStore`、`String encodeHabits(List<Habit>)`、`List<Habit> decodeHabits(String?)`

- [ ] `flutter create --platforms=web --project-name harness_lab .`で雛形を作り、`shared_preferences`を追加
- [ ] 失敗するテストを書く: `2026-03-01`の前日は`2026-02-28`、`2027-01-01`の前日は`2026-12-31`、`tryParse('2026-02-30')`はnull
- [ ] 失敗するテストを書く: 今日と昨日が達成済みなら2、今日が未達成で昨日と一昨日が達成済みなら2、昨日も未達成なら0、`toggle`2回で元に戻る、`normalizeName(' 読書 ')`は`読書`、`normalizeName('　')`はnull
- [ ] 失敗するテストを書く: 往復変換で同値、`decodeHabits(null)`と`decodeHabits('{broken')`は空、不正な要素が混ざっても正常な要素は残る
- [ ] `flutter test`で失敗を確認 → 実装(`previousDay`はUTCで計算) → 成功を確認
- [ ] `docs/spec.md`に設計書5節の規則と「同名の習慣は登録できない(前後の空白を除いて比較)」を書き、コミット

### Task 2: 画面と検証スクリプト

**Files:** Create `lib/ui/habit_page.dart`, `lib/main.dart`, `tool/verify.sh`, `README.md`; Test `test/ui/habit_page_test.dart`

**Interfaces — Consumes:** Task 1のすべて。**Produces:** `HabitPage({required HabitStore store, required DateTime Function() now})`、`tool/verify.sh`(成功0、失敗は非0)

- [ ] 失敗するwidgetテストを書く: 追加すると一覧に出る、空白名は追加されない、チェックで`1日連続`になる、削除で消える、`now`が翌日に変わった後のタップは翌日で記録される、`save`が例外を投げると`保存できませんでした`が出る
- [ ] 失敗を確認 → 実装 → 成功を確認
- [ ] `tool/verify.sh`: `dart format --output=none --set-exit-if-changed lib test`、`flutter analyze`、`flutter test`を順に実行
- [ ] `tool/verify.sh`と`flutter build web`の成功を確認してコミット

### Task 3: 1章 ルールとプロンプト

**Files:** Create `docs/lessons/01-rules-and-prompts.md`, `CLAUDE.md`, `.claude/rules/{domain,ui,testing}.md`

- [ ] 教材をコミットし、`lesson-1-start`を付ける。依頼文の型は「目的・範囲・制約・完了条件・検証方法」。悪い例と良い例、観点表を含める
- [ ] `CLAUDE.md`(40行以内: 構成、検証コマンド、仕様の場所、必須規則)と、`paths`付きrules(`lib/domain/**`、`lib/ui/**`、`test/**`)を作る
- [ ] コミットし、`lesson-1-done`を付ける

### Task 4: 2章 Hooks

**Files:** Create `docs/lessons/02-hooks.md`, `.claude/settings.json`, `.claude/hooks/{guard_files,guard_bash,format_dart,verify_on_stop}.sh`, `tool/test_hooks.sh`

**Interfaces — Produces:** 各hookはstdinのJSONを読み、許可は0、拒否は2と日本語の理由・次の行動をstderrに返す

- [ ] 教材をコミットし、`lesson-2-start`を付ける
- [ ] 先に`tool/test_hooks.sh`を書く。拒否: `.env`と`pubspec.lock`の編集、`git push --force`、`git push origin main`、`git reset --hard`、`git commit --no-verify`。許可: `lib/main.dart`の編集、`.env.example`の編集、`git push origin feature/x`、`flutter test`。Stop: `stop_hook_active: true`なら0、検証失敗なら2、Dartの変更がなければ検証せず0
- [ ] 失敗を確認 → hookと`settings.json`を実装 → 成功を確認。`verify_on_stop.sh`は検証コマンドを環境変数`HARNESS_VERIFY_CMD`で差し替え可能にする
- [ ] Bashの文字列判定は回避できるため、本当の境界は権限設定とmain保護だと教材に明記
- [ ] コミットし、`lesson-2-done`を付ける

### Task 5: 3章 Skills

**Files:** Create `docs/lessons/03-skills.md`, `.claude/skills/{add-feature,fix-bug,find-issue}/SKILL.md`

- [ ] 教材をコミットし、`lesson-3-start`を付ける
- [ ] `add-feature`: 仕様確認 → 失敗するテスト → 実装 → 検証。`fix-bug`: 再現テスト → 原因 → 最小修正 → 検証。`find-issue`: 仕様と実装を比べ、根拠のある課題を最大1件報告し、編集しない(`context: fork`、`agent: Explore`)
- [ ] コミットし、`lesson-3-done`を付ける

### Task 6: 4章 AIコードのテスト

**Files:** Create `docs/lessons/04-testing-ai-code.md`, `labs/bugs/{01-streak-today,02-month-boundary,03-leap-day}.patch`, `labs/bugs/expected.txt`, `tool/run_labs.sh`; Modify `test/domain/local_date_test.dart`

**Interfaces — Produces:** `tool/run_labs.sh`は一時worktreeで各パッチを当ててテストし、`expected.txt`(`<名前> caught|escaped`)と違えば非0

- [ ] パッチとスクリプトを作り、`03-leap-day`だけが`escaped`になることを確認。教材とともにコミットし、`lesson-4-start`を付ける
- [ ] `2028-03-01`の前日は`2028-02-29`というテストを追加し、期待値を`caught`に変えて成功を確認
- [ ] コミットし、`lesson-4-done`を付ける

### Task 7: 5章 レビュー

**Files:** Create `docs/lessons/05-review.md`, `labs/review/bad-change.patch`, `.claude/agents/code-reviewer.md`, `tool/make_review_diff.sh`

- [ ] 問題入り差分(仕様違反、弱められたテスト、握りつぶした例外)と教材をコミットし、`lesson-5-start`を付ける。正解は教材の折りたたみに置く
- [ ] reviewerの`tools`は`Read, Grep, Glob`だけにする。重大度、`file:line`、失敗する状況を必須とし、好みの指摘は禁止
- [ ] `tool/make_review_diff.sh [base]`は差分を`build/review.diff`へ書く
- [ ] コミットし、`lesson-5-done`を付ける

### Task 8: 6章 自動化ループ

**Files:** Create `docs/lessons/06-automation-loop.md`, `.github/workflows/{ci,review,discover,fix}.yml`, `tool/check_fix_policy.sh`, `tool/test_fix_policy.sh`, `tool/smoke.sh`

**Interfaces — Produces:** `tool/check_fix_policy.sh <base> <head>`、`tool/smoke.sh <url> <build-number>`

- [ ] 教材(所有者の作業手順、意図的なずれの説明、手動Issueでの代替手順)をコミットし、`lesson-6-start`を付ける
- [ ] `tool/test_fix_policy.sh`を先に書く。拒否: `.github/`・`.claude/`・`tool/`・`CLAUDE.md`の変更、テストファイルの削除、テストの行削除、`skip:`の追加、テスト追加なし。許可: `lib/`の変更とテスト追加
- [ ] 失敗を確認 → `check_fix_policy.sh`を実装 → 成功を確認
- [ ] `ci.yml`: `verify`(verify、hookテスト、labs、policyテスト。`claude/`ブランチとbotのPRには、base側の`check_fix_policy.sh`を適用)→ mainへのpushだけ`deploy` → `smoke` → 失敗時にIssue作成
- [ ] `review.yml`: 同一リポジトリのPRだけを対象に、読み取りとコメントだけを許可
- [ ] `discover.yml`: 手動起動のみ(`schedule`はコメントアウト)。実行前に`docs/lessons`と`docs/superpowers`を作業コピーから除く。Claudeは読み取り専用で結果をJSONで返し、別のステップが重複確認後に最大1件のIssueを作る
- [ ] `fix.yml`: 所有者が`claude-fix`ラベルを付けたときだけ起動。イベント時点のIssue本文を使い、コメントは読まない。Claudeのジョブは読み取り権限だけとし、別のジョブが差分を検査して`claude/`ブランチとPRを作り、`workflow_dispatch`でCIとレビューを起動する
- [ ] 全ジョブに`permissions`、`timeout-minutes`、`concurrency`、`--max-turns`を設定。actionの入力名は公式の`action.yml`で確認
- [ ] `actionlint`で検査(なければYAML構文の確認だけ行い、その旨を報告)。コミットし、`lesson-6-done`を付ける

### Task 9: ローカル全体の確認

- [ ] `tool/verify.sh`、`tool/test_hooks.sh`、`tool/run_labs.sh`、`tool/test_fix_policy.sh`、`flutter build web`がすべて成功
- [ ] ブラウザで追加、達成、再読み込み後の保持、削除を確認
- [ ] 秘密情報と個人情報の混入を検索し、独立したレビュアーに全体をレビューさせ、重大な指摘を直す

### Task 10: GitHubへの接続と1周

- [ ] 公開リポジトリ`saharamen/flutter-harness-lab`を作り、mainとタグをpush
- [ ] PagesをGitHub Actions方式で有効化し、CI・deploy・smokeの成功を確認
- [ ] mainを保護: PR必須、`verify`必須、管理者にも適用、強制pushと削除を禁止。承認数は0(1人では自分のPRを承認できないため)
- [ ] **所有者:** 認証情報の登録
- [ ] `discover` → 所有者がラベル付け → `fix` → CIとレビュー → 所有者がマージ → deploy → smokeを1周し、結果を6章に記録
