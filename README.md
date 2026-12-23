# flutter-harness-lab

Claude Codeの**ハーネス**(モデルの外側で成功率を上げる仕組み)を、小さなFlutterアプリを題材に学ぶ教材です。

## 準備

- Flutter 3.44.1、Claude Code、jq
- `flutter pub get`
- `tool/verify.sh`が成功することを確認

アプリの起動は`flutter run -d chrome`、仕様は[docs/spec.md](docs/spec.md)にあります。

## 進め方

各章には開始時点と完了時点のタグがあります。開始タグから自分で組み立て、完了タグと見比べます。

```bash
git switch -c my-lesson-1 lesson-1-start
```

```bash
git diff my-lesson-1 lesson-1-done
```

| 章 | 内容 |
|---|---|
| [1](docs/lessons/01-rules-and-prompts.md) | ルールとプロンプト |
| [2](docs/lessons/02-hooks.md) | Hooks |
| [3](docs/lessons/03-skills.md) | Skills |
| [4](docs/lessons/04-testing-ai-code.md) | AIコードのテスト |
| [5](docs/lessons/05-review.md) | レビュー |
| [6](docs/lessons/06-automation-loop.md) | 課題発見からdeployまでの自動化 |
