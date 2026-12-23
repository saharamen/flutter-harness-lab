import 'package:flutter/material.dart';

import 'data/habit_store.dart';
import 'ui/habit_page.dart';

void main() {
  runApp(
    MaterialApp(
      title: '習慣トラッカー',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: HabitPage(store: PrefsHabitStore(), now: DateTime.now),
    ),
  );
}
