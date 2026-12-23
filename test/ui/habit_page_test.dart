import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harness_lab/data/habit_store.dart';
import 'package:harness_lab/domain/habit.dart';
import 'package:harness_lab/domain/local_date.dart';
import 'package:harness_lab/ui/habit_page.dart';

class MemoryStore implements HabitStore {
  MemoryStore([this.habits = const []]);

  List<Habit> habits;
  bool failOnLoad = false;
  bool failOnSave = false;

  @override
  Future<List<Habit>> load() async {
    if (failOnLoad) throw StateError('読み込み失敗');
    return habits;
  }

  @override
  Future<void> save(List<Habit> habits) async {
    if (failOnSave) throw StateError('保存失敗');
    this.habits = habits;
  }
}

void main() {
  late DateTime now;

  setUp(() => now = DateTime(2026, 12, 23, 23, 50));

  Future<void> pumpPage(WidgetTester tester, HabitStore store) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HabitPage(store: store, now: () => now),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> addHabit(WidgetTester tester, String name) async {
    await tester.tap(find.byTooltip('習慣を追加'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name);
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();
  }

  testWidgets('習慣がなければ案内を表示する', (tester) async {
    await pumpPage(tester, MemoryStore());

    expect(find.text('最初の習慣を追加しましょう'), findsOneWidget);
  });

  testWidgets('追加した習慣が一覧に出て保存される', (tester) async {
    final store = MemoryStore();
    await pumpPage(tester, store);

    await addHabit(tester, ' 読書 ');

    expect(find.text('読書'), findsOneWidget);
    expect(store.habits.single.name, '読書');
  });

  testWidgets('空白だけの名前は追加されない', (tester) async {
    final store = MemoryStore();
    await pumpPage(tester, store);

    await addHabit(tester, '　');

    expect(find.text('名前を入力してください'), findsOneWidget);
    expect(store.habits, isEmpty);
  });

  testWidgets('達成すると連続日数が増える', (tester) async {
    await pumpPage(tester, MemoryStore([Habit(id: '1', name: '読書')]));
    expect(find.text('0日連続'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(find.text('1日連続'), findsOneWidget);
  });

  testWidgets('削除すると一覧と保存データから消える', (tester) async {
    final store = MemoryStore([Habit(id: '1', name: '読書')]);
    await pumpPage(tester, store);

    await tester.tap(find.byTooltip('読書を削除'));
    await tester.pumpAndSettle();

    expect(find.text('読書'), findsNothing);
    expect(store.habits, isEmpty);
  });

  testWidgets('開いたまま日付が変わったら、操作した日の達成になる', (tester) async {
    final store = MemoryStore([Habit(id: '1', name: '読書')]);
    await pumpPage(tester, store);

    now = DateTime(2026, 12, 24, 0, 5);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(store.habits.single.doneDates, {LocalDate(2026, 12, 24)});
  });

  testWidgets('読み込みに失敗したら知らせ、上書きを防ぐため追加させない', (tester) async {
    await pumpPage(tester, MemoryStore()..failOnLoad = true);

    expect(find.text('習慣を読み込めませんでした'), findsOneWidget);
    expect(find.byTooltip('習慣を追加'), findsNothing);
  });

  testWidgets('保存に失敗したら知らせる', (tester) async {
    final store = MemoryStore([Habit(id: '1', name: '読書')])..failOnSave = true;
    await pumpPage(tester, store);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    expect(find.text('保存できませんでした'), findsOneWidget);
  });
}
