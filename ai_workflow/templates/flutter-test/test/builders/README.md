# test/builders – DỮ LIỆU test dựng bằng builder (không phải bản giả của lớp app)

Chỉ tạo dữ liệu (model, JSON mẫu) để đưa vào nguồn dữ liệu/storage; code THẬT của app xử lý nó. Không đặt `Fake<X>`/`Mock<X>` của lớp `lib/` ở đây.

Một builder mỗi model: giá trị mặc định HỢP LỆ, đổi từng trường bằng tham số; thêm biến thể "xấu" để test biên
(xem skill flutter-testing → references/rule-hostile-data.md: text rất dài, rỗng, ký tự đặc biệt, số cực trị).

```dart
Booking aBooking({int id = 1, String name = 'Chuyến đi thử', DateTime? date}) =>
    Booking(id: id, name: name, date: date ?? DateTime.utc(2026, 1, 15));

final longName = aBooking(name: 'Rất dài ' * 40);
```
- Dữ liệu thời gian là DỮ LIỆU mẫu được (`DateTime.utc(...)`); builder không gọi `DateTime.now()` (kết quả không đổi giữa các lần chạy); test cần tua thời gian dùng `fakeAsync`/`package:clock` (skill `flutter-testing` → `rule-real-stack.md`), không thì assert theo quan hệ.
- Không dùng dữ liệu thật của khách hàng; không secret.
- Builder chỉ tạo dữ liệu – không chứa assert.
