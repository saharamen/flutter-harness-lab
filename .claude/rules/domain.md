---
paths:
  - "lib/domain/**"
---

# domain層

- Flutterと`lib/data`、`lib/ui`をimportしない。画面なしで速くテストするため
- `DateTime.now()`を呼ばない。現在日付は引数で受け取る。テストで日付を固定するため
- 日付は`LocalDate`で扱う。1日の増減はUTCで計算する。夏時間の日は24時間とは限らないため
- クラスは不変にし、変更後の値を返す
