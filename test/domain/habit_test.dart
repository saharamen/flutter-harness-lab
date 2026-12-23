import 'package:flutter_test/flutter_test.dart';
import 'package:harness_lab/domain/habit.dart';
import 'package:harness_lab/domain/local_date.dart';

void main() {
  final today = LocalDate(2026, 12, 23);
  final yesterday = LocalDate(2026, 12, 22);
  final twoDaysAgo = LocalDate(2026, 12, 21);

  Habit habit(Set<LocalDate> doneDates) =>
      Habit(id: '1', name: '読書', doneDates: doneDates);

  group('streak', () {
    test('今日と昨日が達成済みなら2', () {
      expect(habit({today, yesterday}).streak(today), 2);
    });

    test('今日が未達成なら昨日から数える', () {
      expect(habit({yesterday, twoDaysAgo}).streak(today), 2);
    });

    test('今日も昨日も未達成なら0', () {
      expect(habit({twoDaysAgo}).streak(today), 0);
    });

    test('途切れた日より前は数えない', () {
      expect(habit({today, twoDaysAgo}).streak(today), 1);
    });
  });

  group('toggle', () {
    test('未達成の日を達成済みにする', () {
      expect(habit({}).toggle(today).isDoneOn(today), isTrue);
    });

    test('2回行うと元に戻る', () {
      expect(habit({yesterday}).toggle(today).toggle(today).doneDates, {
        yesterday,
      });
    });
  });

  group('normalizeName', () {
    test('前後の空白を除く', () {
      expect(Habit.normalizeName(' 読書 '), '読書');
    });

    test('全角空白だけならnull', () {
      expect(Habit.normalizeName('　'), isNull);
    });
  });
}
