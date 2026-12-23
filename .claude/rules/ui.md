---
paths:
  - "lib/ui/**"
---

# ui層

- 業務の規則を書かない。`lib/domain`に置いて呼び出す
- `DateTime.now()`を直接呼ばず、`HabitPage.now`を使う
- 日付は操作した時点で取得する。画面を開いたまま日付が変わることがあるため
- `await`の後で`context`や`setState`を使う前に、`mounted`を確認する
- アイコンだけのボタンには`tooltip`を付ける。読み上げとテストに使うため
- 失敗を握りつぶさず、日本語で画面に表示する
