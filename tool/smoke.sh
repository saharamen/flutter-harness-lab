#!/usr/bin/env bash
# 公開したアプリが、期待した版で配信されているか確かめる。
# 使い方: tool/smoke.sh <URL> <ビルド番号>
# SMOKE_ATTEMPTSで試行回数を変えられる(既定12回、5秒間隔)。
set -uo pipefail
url=${1%/}
expected=$2
attempts=${SMOKE_ATTEMPTS:-12}

get() { curl -fsS --max-time 10 "$url/$1?check=$RANDOM"; }

check() {
  local actual
  actual=$(get version.json | jq -r '.build_number') || return 1
  [[ $actual == "$expected" ]] || { echo "版が違います (期待 $expected、実際 $actual)"; return 1; }
  # grep -qは途中で読み終えてcurlを失敗させるため、一度変数に入れる。
  local html
  html=$(get '') || return 1
  [[ $html == *flutter_bootstrap.js* ]] || { echo '入口のHTMLが違います'; return 1; }
  get flutter_bootstrap.js >/dev/null && get main.dart.js >/dev/null
}

for ((i = 1; i <= attempts; i++)); do
  if check; then
    echo "OK: $url (ビルド $expected)"
    exit 0
  fi
  [[ $i -lt $attempts ]] && sleep 5
done
echo "NG: $url を確認できませんでした" >&2
exit 1
