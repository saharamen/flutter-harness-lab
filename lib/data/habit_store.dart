import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/habit.dart';
import '../domain/local_date.dart';

abstract interface class HabitStore {
  Future<List<Habit>> load();
  Future<void> save(List<Habit> habits);
}

class PrefsHabitStore implements HabitStore {
  static const _key = 'habits';

  @override
  Future<List<Habit>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.get(_key);
    return decodeHabits(raw is String ? raw : null);
  }

  @override
  Future<void> save(List<Habit> habits) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, encodeHabits(habits))) {
      throw StateError('習慣を保存できませんでした');
    }
  }
}

String encodeHabits(List<Habit> habits) => jsonEncode([
  for (final habit in habits)
    {
      'id': habit.id,
      'name': habit.name,
      'doneDates': [for (final date in habit.doneDates) date.toString()],
    },
]);

/// 壊れたデータでも起動できるよう、読めない要素だけを捨てる。
List<Habit> decodeHabits(String? raw) {
  if (raw == null) return [];
  final Object? json;
  try {
    json = jsonDecode(raw);
  } on FormatException {
    return [];
  }
  if (json is! List) return [];
  return [for (final item in json) ?_decodeHabit(item)];
}

Habit? _decodeHabit(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final rawName = json['name'];
  if (id is! String || rawName is! String) return null;
  final name = Habit.normalizeName(rawName);
  if (name == null) return null;
  final dates = json['doneDates'];
  return Habit(
    id: id,
    name: name,
    doneDates: {
      if (dates is List)
        for (final date in dates)
          if (date is String) ?LocalDate.tryParse(date),
    },
  );
}
