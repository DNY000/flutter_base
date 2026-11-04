import 'package:base_project/shared/shared.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StringExt Tests', () {
    test('capitalizeFirst viết hoa chữ cái đầu tiên và giữ nguyên chuỗi', () {
      expect('hello'.capitalizeFirst(), 'Hello');
      expect(''.capitalizeFirst(), '');
      expect('a'.capitalizeFirst(), 'A');
      expect('World'.capitalizeFirst(), 'World');
    });

    test('toTitleCase chuẩn hóa từng từ thành dạng Title Case', () {
      expect('hello world'.toTitleCase(), 'Hello World');
      expect('hELLO wORLD'.toTitleCase(), 'Hello World');
      expect('flutter clean architecture'.toTitleCase(),
          'Flutter Clean Architecture');
      expect(''.toTitleCase(), '');
    });

    test('isValidEmail kiểm tra định dạng email hợp lệ và từ chối email sai',
        () {
      expect('user@example.com'.isValidEmail, isTrue);
      expect('user.name+tag@domain.co.uk'.isValidEmail, isTrue);
      expect('plainaddress'.isValidEmail, isFalse);
      expect('@missingusername.com'.isValidEmail, isFalse);
      expect('user@.com.my'.isValidEmail, isFalse);
      expect('<script>alert("xss")</script>@domain.com'.isValidEmail, isFalse);
    });

    test('isValidPhone kiểm tra số điện thoại Việt Nam hợp lệ', () {
      expect('0987654321'.isValidPhone, isTrue);
      expect('+84987654321'.isValidPhone, isTrue);
      expect('0321234567'.isValidPhone, isTrue);
      expect('0521234567'.isValidPhone, isTrue);
      expect('0721234567'.isValidPhone, isTrue);
      expect('0821234567'.isValidPhone, isTrue);
      expect('1234567890'.isValidPhone, isFalse);
      expect('098765432'.isValidPhone, isFalse); // 9 số
      expect('09876543210'.isValidPhone, isFalse); // 11 số
    });
  });

  group('NullableStringExt Tests', () {
    test('isNullOrEmpty nhận biết chuỗi null, rỗng hoặc toàn khoảng trắng', () {
      String? nullStr;
      expect(nullStr.isNullOrEmpty, isTrue);
      expect(''.isNullOrEmpty, isTrue);
      expect('   '.isNullOrEmpty, isTrue);
      expect('valid'.isNullOrEmpty, isFalse);
    });

    test('isNotNullOrEmpty trả về true khi chuỗi có nội dung', () {
      expect('hello'.isNotNullOrEmpty, isTrue);
      String? nullStr;
      expect(nullStr.isNotNullOrEmpty, isFalse);
      expect('   '.isNotNullOrEmpty, isFalse);
    });

    test('orEmpty trả về chuỗi thay thế khi null', () {
      String? nullStr;
      expect(nullStr.orEmpty(), '');
      expect(nullStr.orEmpty('fallback'), 'fallback');
      expect('content'.orEmpty('fallback'), 'content');
    });
  });

  group('DateExt & NumberExt Tests', () {
    final testDate = DateTime(2026, 11, 4, 15, 30);

    test('toDateString định dạng ngày tháng theo pattern', () {
      expect(testDate.toDateString(), '04/11/2026');
      expect(testDate.toDateString(pattern: 'yyyy-MM-dd'), '2026-11-04');
    });

    test('toDateTimeString định dạng cả ngày và giờ', () {
      expect(testDate.toDateTimeString(), '04/11/2026 15:30');
    });

    test('toTimeString định dạng chỉ giờ phút', () {
      expect(testDate.toTimeString(), '15:30');
    });

    test('isSameDay so sánh chính xác cùng ngày khác giờ', () {
      final sameDayLater = DateTime(2026, 11, 4, 23, 59);
      final nextDay = DateTime(2026, 11, 5, 0, 1);
      expect(testDate.isSameDay(sameDayLater), isTrue);
      expect(testDate.isSameDay(nextDay), isFalse);
    });

    test('NumberExt toCurrency định dạng tiền tệ', () {
      final formatted = 500000.toCurrency();
      expect(formatted.contains('500.000'), isTrue);
    });

    test('NumberExt toFormattedNumber định dạng số với dấu phân cách', () {
      expect(1000000.toFormattedNumber(), '1,000,000');
    });
  });
}
