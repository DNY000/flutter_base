# Dữ liệu xấu – checklist cho widget test / e2e

Màn hình chỉ chạy đúng với dữ liệu đẹp thì chưa xong. Với mỗi màn hình/widget được giao, chọn các dòng **áp dụng được**
(không cần đủ hết) và test ít nhất: 1 dòng nhóm A, 1 dòng nhóm B, và mọi dòng nhóm C nếu màn hình hiển thị số/ngày/tiền.
Dòng không áp dụng → bỏ, không viết test cho có. Ý tưởng từ `harden` của impeccable (Apache-2.0), viết lại cho Flutter.

## A. Nội dung cực đoan
| Trường hợp | Giá trị thử | Mong đợi |
|---|---|---|
| Text rất dài | tên 80 ký tự, mô tả 2.000 ký tự, từ dài không dấu cách (`Supercalifragilistic…`, URL) | ellipsis/wrap đúng thiết kế, **không overflow** (tìm `RenderFlex overflowed` – test fail nếu có) |
| Rỗng / 1 ký tự | `''`, `'A'`, chỉ dấu cách | không vỡ layout, placeholder hoặc ẩn đúng; nút gửi disabled nếu bắt buộc |
| Emoji, dấu, RTL | `'Åsa Öberg 💪🏽'`, `'Nguyễn Thị Hường'`, `'مرحبا'` | hiển thị đủ, cắt không làm vỡ ký tự ghép (grapheme) |
| Số lớn | 1.234.567 bước, 99.999 kcal, 1000+ mục | không tràn ô, định dạng phân cách đúng |
| Danh sách | 0 mục (empty state), 1 mục, 1.000 mục | empty state có hướng dẫn hành động; danh sách dài dùng `ListView.builder` (không build hết) |
| Ảnh | URL lỗi, ảnh 8000px, ảnh dọc/ngang cực đoan | `errorBuilder` có placeholder, không giật, giữ tỉ lệ |

## B. Lỗi & mạng
| Trường hợp | Cách tạo tình huống | Mong đợi |
|---|---|---|
| Mất mạng / timeout | máy chủ thử trễ quá timeout của client (`TestApiServer.respond(..., delay: …)` lớn hơn timeout của app) → code thật ném `TimeoutException`. Chỉ cần kiểm logic timeout của lớp thật (không cần HTTP) thì nguồn "treo" (`Completer().future`) + `fakeAsync` + `elapse(timeout)` cho kết quả tức thì (`rule-real-stack.md`). `TestApiServer` chưa hỗ trợ ngắt/đóng kết nối giữa chừng (`SocketException`) → ghi "chưa test" hoặc dùng máy ảo tắt mạng (Maestro/Patrol) | thông báo lỗi có hành động (Thử lại), không spinner vô hạn |
| 401 / 403 | máy chủ thử trả 401, 403 | 401 → luồng đăng nhập lại; 403 → báo không có quyền, không crash |
| 404 / 422 / 500 | máy chủ thử trả lỗi kèm body `errorKey` | hiện thông báo theo `errorKey` (đã dịch), không nuốt lỗi (`catch` rỗng = bug) |
| Bấm 2 lần | `tester.tap` 2 lần liên tiếp trước khi `pump` | chỉ gửi 1 request; nút disabled khi đang gửi |
| Rời màn hình giữa chừng | pop trong lúc Future chưa xong | không `setState`/`notifyListeners` sau dispose (lỗi console) |
| Dữ liệu thiếu field | JSON thiếu field optional, `null` ở field số | model không crash (`fromJson` an toàn), UI hiện `–` hoặc ẩn |

## C. Ngôn ngữ, số, ngày (app đa ngôn ngữ / nhiều loại tiền)
| Trường hợp | Giá trị thử | Mong đợi |
|---|---|---|
| Bản dịch dài hơn | chạy test với locale dài nhất dự án (vd `de`/`fi` thường dài hơn `en` ~30%) | nút/tab/label không cắt chữ quan trọng |
| Dấu thập phân theo locale | `de`/`vi`: `1.234,5` · `en`: `1,234.5` | dùng `NumberFormat` theo locale, KHÔNG `toString()`; ô nhập chấp nhận dấu của locale (theo quy định định dạng số của dự án) |
| Tiền tệ | `NumberFormat.currency(locale:, name: <mã tiền của dự án>)` | ký hiệu/thứ tự đúng locale, không ghép chuỗi `'$amount kr'` |
| Ngày giờ, múi giờ | 23:30 UTC → đã sang ngày khác ở múi giờ người dùng; đầu tuần thứ Hai | `DateFormat` theo locale; so ngày theo giờ địa phương |
| Cỡ chữ hệ thống lớn | `tester.platformDispatcher.textScaleFactorTestValue = 2.0` (+ `addTearDown(tester.platformDispatcher.clearAllTestValues)`); không bọc `MediaQuery(data: MediaQueryData(…))` (size thành 0×0) | không overflow, không chồng chữ (skill `flutter-accessibility`) |
| Màn hình nhỏ | `tester.view.physicalSize = Size(320, 640)` (+ `devicePixelRatio = 1`) | không overflow; nội dung cuộn được |
| Bàn phím mở | e2e: focus ô nhập cuối form | ô nhập và nút gửi không bị bàn phím che |

## Mẫu nhanh (widget test)
```dart
testWidgets('tên rất dài không overflow ở màn hình nhỏ, chữ lớn', (tester) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2.0;   // chữ lớn x2, giữ nguyên kích thước màn (✔ size 320×640, chữ ×2)
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await pumpApp(tester, buildScreen(name: 'A' * 80));          // helper của dự án (pumpApp…) – KHÔNG bọc MediaQuery(data: MediaQueryData(…)): size = 0×0
  expect(tester.takeException(), isNull);  // RenderFlex overflow → exception
});
```
