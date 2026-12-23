import 'package:flutter_test/flutter_test.dart';
import 'package:harness_lab/domain/local_date.dart';

void main() {
  group('previousDay', () {
    test('月初の前日は前月の末日', () {
      expect(LocalDate(2026, 3, 1).previousDay, LocalDate(2026, 2, 28));
    });

    test('うるう年の3月1日の前日は2月29日', () {
      expect(LocalDate(2028, 3, 1).previousDay, LocalDate(2028, 2, 29));
    });

    test('元日の前日は前年の大晦日', () {
      expect(LocalDate(2027, 1, 1).previousDay, LocalDate(2026, 12, 31));
    });
  });

  test('DateTimeの時刻を捨てる', () {
    expect(
      LocalDate.fromDateTime(DateTime(2026, 12, 23, 23, 59)),
      LocalDate(2026, 12, 23),
    );
  });

  test('yyyy-MM-dd形式の文字列になる', () {
    expect(LocalDate(2026, 1, 2).toString(), '2026-01-02');
  });

  group('tryParse', () {
    test('正しい日付を読み取る', () {
      expect(LocalDate.tryParse('2026-01-02'), LocalDate(2026, 1, 2));
    });

    test('存在しない日付はnull', () {
      expect(LocalDate.tryParse('2026-02-30'), isNull);
    });

    test('形式が違えばnull', () {
      expect(LocalDate.tryParse('2026/01/02'), isNull);
    });
  });
}
