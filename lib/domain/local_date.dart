/// 時刻を持たない、端末のローカル日付。
class LocalDate {
  const LocalDate(this.year, this.month, this.day);

  LocalDate.fromDateTime(DateTime value)
    : this(value.year, value.month, value.day);

  final int year;
  final int month;
  final int day;

  /// `yyyy-MM-dd`を読み取る。形式違いや存在しない日付はnull。
  static LocalDate? tryParse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) return null;
    final date = LocalDate(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    // DateTimeは2月30日を3月2日に直すため、変化したら存在しない日付。
    final normalized = LocalDate.fromDateTime(
      DateTime.utc(date.year, date.month, date.day),
    );
    return normalized == date ? date : null;
  }

  /// 夏時間の影響を受けないよう、UTCで計算する。
  LocalDate get previousDay =>
      LocalDate.fromDateTime(DateTime.utc(year, month, day - 1));

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() {
    String pad(int value, int width) => value.toString().padLeft(width, '0');
    return '${pad(year, 4)}-${pad(month, 2)}-${pad(day, 2)}';
  }
}
