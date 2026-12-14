# Leak test (leak_tracker) – nightly báo, MR không chặn

Thêm dev dependency `leak_tracker_flutter_testing` (hỏi người dùng trước khi thêm package), rồi trong `test/flutter_test_config.dart` (gộp với config Alchemist nếu có):
```dart
import 'dart:async';
import 'dart:io';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  if (Platform.environment['LEAK_TRACKING'] == 'true') {        // dev e2e nightly đặt biến này
    LeakTesting.enable();
    var settings = LeakTesting.settings.withIgnored(createdByTestHelpers: true);
    final diagnostics = Platform.environment['LEAK_DIAGNOSTICS'];   // off | full | (trống = mặc định)
    if (diagnostics != 'off') settings = settings.withCreationStackTrace();   // log nêu file:dòng nơi TẠO đối tượng rò rỉ
    if (diagnostics == 'full') settings = settings.withDisposalStackTrace().withRetainingPath();
    LeakTesting.settings = settings;
  }
  await testMain();                                              // hoặc AlchemistConfig.runWithConfig(..., run: testMain)
}
```
- Bắt object của Flutter không dispose (`TextEditingController`, `AnimationController`, `FocusNode`, `ScrollController`, `ChangeNotifier`…) tạo ra trong `testWidgets`. Báo cáo gốc của leak_tracker: `notDisposed: … TextEditingController: test: <tên test>` (+ `context: start:` là stack lúc tạo).
- `dev test run` rút gọn báo cáo đó thành dòng đọc được trong output: `notDisposed TextEditingController – test "…" – tạo tại test/x_test.dart:6:24` (đối tượng tạo trong code app thì là `lib/…:dòng`). Dòng "Expected: leak free" của leak_tracker không còn là thông tin duy nhất; bản đầy đủ nằm ở `.devtools/test/nightly.log`.
- Chẩn đoán (đo trên Flutter 3.47, leak_tracker 11 / leak_tracker_flutter_testing 3.0.10; bộ thử cực đoan 60 test × 40 TextField): không tracking ≈5s, tracking ≈12s, + stack lúc tạo ≈15–20s (+25–70%), + stack lúc dispose ≈27–40s. Vì vậy mặc định chỉ bật stack lúc TẠO và CHỈ khi `LEAK_TRACKING=true` (nightly) – MR/fast không đổi. `LEAK_DIAGNOSTICS=off` tắt hẳn stack (suite rất lớn, nightly quá chậm); `LEAK_DIAGNOSTICS=full` thêm stack lúc dispose + đường giữ đối tượng (chậm hơn nhiều) – chỉ bật khi đang truy một rò rỉ cụ thể: `LEAK_DIAGNOSTICS=full LEAK_TRACKING=true flutter test test/x_test.dart`.
- Loại báo cáo: `notDisposed` (không gọi `dispose`; đã kiểm chứng) · `notGCed` (đã dispose nhưng còn bị giữ tham chiếu – theo tài liệu leak_tracker, dùng `full` để xem đường giữ; chưa tái hiện được ở đây) · `gcedLate` (GC trễ).
- Chạy ở máy: `LEAK_TRACKING=true flutter test`. Bỏ một test (leak từ package ngoài): `testWidgets('…', experimentalLeakTesting: LeakTesting.settings.withIgnoredAll(), …)` – `experimentalLeakTesting` là API THỬ NGHIỆM của Flutter (📖 tài liệu `testWidgets` không khuyên dùng ngoài framework): tên/hành vi có thể đổi, khi nâng Flutter hoặc leak_tracker thì xem lại.
- Leak báo trong nightly → sửa dispose (luật tương ứng ui-lint LC001/LC002), không tắt leak test.

## Kiểm tra xong
- [ ] `flutter_test_config.dart` bật leak tracking theo biến môi trường, không bật mặc định ở MR. · [ ] Leak báo ra đã sửa `dispose`, không tắt test.
