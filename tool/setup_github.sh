#!/usr/bin/env bash
# 自動化ループに必要なGitHubの設定を行う。何度実行しても同じ結果になる。
# リポジトリにmainブランチができた後に実行する。
# 使い方: tool/setup_github.sh <所有者/リポジトリ>
set -euo pipefail
repo=${1:?使い方: tool/setup_github.sh <所有者/リポジトリ>}

echo '1/5 ラベルを作成'
gh label create claude-found --repo "$repo" --force --color 1D76DB --description 'Claudeが見つけた課題' >/dev/null
gh label create claude-fix --repo "$repo" --force --color D93F0B --description 'Claudeによる修正を所有者が承認' >/dev/null

echo '2/5 ワークフローの既定権限を読み取りにし、PRの作成を許可'
gh api -X PUT "repos/$repo/actions/permissions/workflow" \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true

echo '3/5 PagesをGitHub Actionsから公開'
if gh api "repos/$repo/pages" >/dev/null 2>&1; then
  gh api -X PUT "repos/$repo/pages" -f build_type=workflow
else
  gh api -X POST "repos/$repo/pages" -f build_type=workflow >/dev/null
fi

echo '4/5 mainを保護'
# 1人では自分のPRを承認できないため、必要な承認数は0にする。
gh api -X PUT "repos/$repo/branches/main/protection" --input - >/dev/null <<'JSON'
{
  "required_status_checks": {"strict": false, "contexts": ["verify"]},
  "enforce_admins": true,
  "required_pull_request_reviews": {"required_approving_review_count": 0},
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON

echo '5/5 deployを有効化'
gh variable set DEPLOY_ENABLED --repo "$repo" --body true

echo '完了しました'
