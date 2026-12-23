import 'package:flutter_test/flutter_test.dart';
import 'package:harness_lab/data/habit_store.dart';
import 'package:harness_lab/domain/habit.dart';
import 'package:harness_lab/domain/local_date.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final reading = Habit(
    id: '1',
    name: '読書',
    doneDates: {LocalDate(2026, 12, 22), LocalDate(2026, 12, 23)},
  );

  void expectReading(Habit actual) {
    expect(actual.id, '1');
    expect(actual.name, '読書');
    expect(actual.doneDates, reading.doneDates);
  }

  group('decodeHabits', () {
    test('書き出した内容を元に戻せる', () {
      expectReading(decodeHabits(encodeHabits([reading])).single);
    });

    test('未保存なら空', () {
      expect(decodeHabits(null), isEmpty);
    });

    test('壊れたJSONなら空', () {
      expect(decodeHabits('{broken'), isEmpty);
    });

    test('一覧でないJSONなら空', () {
      expect(decodeHabits('{"id":"1"}'), isEmpty);
    });

    test('不正な要素を除き、正常な要素は残す', () {
      const raw =
          '[null, {"id":2}, {"id":"3","name":" "},'
          ' {"id":"1","name":"読書",'
          '"doneDates":["2026-12-22","2026-12-23","2026-02-30",5]}]';

      expectReading(decodeHabits(raw).single);
    });
  });

  test('PrefsHabitStoreは保存した習慣を読み込む', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PrefsHabitStore();

    await store.save([reading]);

    expectReading((await store.load()).single);
  });
}
