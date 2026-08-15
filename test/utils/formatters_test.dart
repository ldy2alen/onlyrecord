import 'package:flutter_test/flutter_test.dart';
import 'package:onlyrecord/utils/formatters.dart';

void main() {
  group('Formatters.currency', () {
    test('金额带 ¥ 符号和两位小数', () {
      expect(Formatters.currency(1234.5), '¥1,234.50');
    });

    test('整数金额补两位小数', () {
      expect(Formatters.currency(0), '¥0.00');
    });

    test('负数金额', () {
      expect(Formatters.currency(-42.5), '-¥42.50');
    });
  });

  group('Formatters.date', () {
    test('格式化为 yyyy-MM-dd', () {
      expect(Formatters.date(DateTime(2026, 5, 1)), '2026-05-01');
    });

    test('月份和日期补零', () {
      expect(Formatters.date(DateTime(2026, 12, 31)), '2026-12-31');
    });
  });

  group('Formatters.month', () {
    test('格式化为 yyyy年MM月', () {
      expect(Formatters.month(DateTime(2026, 5, 1)), '2026年05月');
    });
  });

  group('Formatters.dateGroup', () {
    test('格式化为 MM/dd', () {
      expect(Formatters.dateGroup(DateTime(2026, 5, 1)), '05/01');
    });
  });
}
