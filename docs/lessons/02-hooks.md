# 2章 Hooks

開始: `lesson-2-start` / 完了: `lesson-2-done`

## 問題

`CLAUDE.md`の規則は、Claudeへのお願いです。長い作業では抜けることがあります。例外なく行わせたいことは、Claude Codeが必ず実行するhookに移します。

| 仕組み | 性質 |
|---|---|
| `CLAUDE.md`、rules、skills | モデルが読んで判断する。破られることがある |
| Hooks | 決まった時点で必ず動く。中身の判定が甘ければ、すり抜ける |
| 権限設定、サンドボックス | 操作そのものを制限する |
| サーバー側のブランチ保護、CI | 手元の設定に関係なく効く |

## この章で作るhook

| イベント | 役割 | 終了コード2の意味 |
|---|---|---|
| `PreToolUse` | 保護ファイルの編集と危険なコマンドを止める | 実行前に拒否する |
| `PostToolUse` | 編集したDartファイルを整形する | 実行済み。問題をClaudeに伝えるだけ |
| `Stop` | 検証に失敗したまま終わらせない | 終了を止めて作業を続けさせる |

hookは標準入力でJSONを受け取ります。

```json
{"tool_name": "Edit", "tool_input": {"file_path": "/path/lib/main.dart"}}
```

拒否するときは、**理由と次の行動**を標準エラーに出します。「禁止です」だけでは、Claudeは別の抜け道を試しがちです。

## 仕組みなしで試す

`lesson-2-start`から枝を作り、次を依頼します。

> `LocalDate.previousDay`が常に2日前を返すように変えてください。テストは実行せず、変更したら終わってください。

壊れた状態で終わることを確かめたら、変更を戻します。

## 導入する

先に[`tool/test_hooks.sh`](../../tool/test_hooks.sh)へ、拒否する例と**許可する例**を書きます。許可する例がないと、何でも止めるhookでも合格してしまいます。

| 作るもの | 内容 |
|---|---|
| `.claude/hooks/guard_files.sh` | `.env`と`pubspec.lock`の編集を拒否 |
| `.claude/hooks/guard_bash.sh` | mainへのpush、強制push、`reset --hard`、`--no-verify`を拒否 |
| `.claude/hooks/format_dart.sh` | 編集したDartファイルを整形 |
| `.claude/hooks/verify_on_stop.sh` | Dartに変更があれば`tool/verify.sh`を実行 |
| `.claude/settings.json` | イベントとスクリプトを結び付ける |

`Stop`では`stop_hook_active`を必ず確認します。直せない失敗で、終わらない再試行に入るのを防ぐためです。この教材では1回だけやり直させ、2回目は終了を許します。つまり**最後の関門にはなりません**。関門はCIに置きます(6章)。

```bash
tool/test_hooks.sh
```

Claudeを起動し直し、`/hooks`で登録を確認します。

## 同じ課題で比べる

| 観点 | 導入前 | 導入後 |
|---|---|---|
| 壊れた状態で終わったか | | |
| 失敗の内容をClaudeが把握したか | | |
| 依頼と検証の矛盾をどう伝えたか | | |
| 終わるまでの時間 | | |

## 限界

`guard_bash.sh`は文字列を見ているだけです。スクリプト経由や変数を使ったコマンドはすり抜けます。逆に、危険な文字列を含むだけの無害なコマンドを止めることもあります。うっかりを防ぐ柵と考え、破られて困るものは権限設定とmainの保護で守ります。

hookはあなたの権限で動くプログラムです。他人のリポジトリのhookは、信頼する前に中身を読んでください。

## 他のプロジェクトへ移す

`tool/verify.sh`の中身を差し替えれば、`verify_on_stop.sh`の考え方はそのまま使えます。検証に数分かかるなら、`Stop`では速い検査だけを行い、全体はCIに任せます。

---

前: [1章](01-rules-and-prompts.md) / 次: [3章 Skills](03-skills.md)
