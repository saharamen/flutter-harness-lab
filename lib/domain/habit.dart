import 'local_date.dart';

class Habit {
  Habit({
    required this.id,
    required this.name,
    Set<LocalDate> doneDates = const {},
  }) : doneDates = Set.unmodifiable(doneDates);

  final String id;
  final String name;
  final Set<LocalDate> doneDates;

  /// 前後の空白を除いた名前。空なら登録できないのでnull。
  static String? normalizeName(String input) {
    final name = input.trim();
    return name.isEmpty ? null : name;
  }

  bool isDoneOn(LocalDate date) => doneDates.contains(date);

  Habit toggle(LocalDate date) => Habit(
    id: id,
    name: name,
    doneDates: isDoneOn(date)
        ? doneDates.difference({date})
        : {...doneDates, date},
  );

  /// 連続達成日数。今日が未達成でも、昨日までの連続は途切れない。
  int streak(LocalDate today) {
    var date = isDoneOn(today) ? today : today.previousDay;
    var count = 0;
    while (isDoneOn(date)) {
      count++;
      date = date.previousDay;
    }
    return count;
  }
}
