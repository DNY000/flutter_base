import 'package:base_project/core/utils/debouncer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Debouncer Tests', () {
    test('run trì hoãn và chỉ thực thi action cuối cùng sau delay', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 100));
      int callCount = 0;
      String lastValue = '';

      debouncer.run(() {
        callCount++;
        lastValue = 'A';
      });

      debouncer.run(() {
        callCount++;
        lastValue = 'B';
      });

      debouncer.run(() {
        callCount++;
        lastValue = 'C';
      });

      // Trước khi đủ delay, chưa có action nào thực thi
      expect(callCount, 0);

      await Future<void>.delayed(const Duration(milliseconds: 150));

      // Chỉ action cuối cùng được gọi
      expect(callCount, 1);
      expect(lastValue, 'C');

      debouncer.dispose();
    });

    test('cancel hủy bỏ timer đang chờ', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 100));
      int callCount = 0;

      debouncer.run(() => callCount++);
      debouncer.cancel();

      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(callCount, 0);
      debouncer.dispose();
    });

    test('dispose hủy bỏ timer an toàn', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 100));
      int callCount = 0;

      debouncer.run(() => callCount++);
      debouncer.dispose();

      await Future<void>.delayed(const Duration(milliseconds: 150));

      expect(callCount, 0);
    });
  });
}
