# Golden test với Alchemist

Golden test = chụp widget thành ảnh PNG, commit ảnh, lần sau so từng pixel → bắt lỗi giao diện thay đổi ngoài ý muốn
(padding, màu, overflow, chữ lớn) mà widget test bằng `find` không thấy.
Alchemist (pub.dev/packages/alchemist) giải quyết vấn đề lớn nhất của golden thuần Flutter: **ảnh khác nhau giữa macOS
(máy dev) và Linux (CI)**. Nó sinh 2 loại ảnh:

| Loại | Thư mục | Font | Dùng để |
|---|---|---|---|
| CI golden | `goldens/ci/` cạnh file test | Ahem (ô vuông), chữ bị che bằng khối màu, không bóng đổ | **Gate** – giống hệt trên mọi máy → commit |
| Platform golden | `goldens/macos/` (…`linux/`, `windows/`) | Font thật | Người xem bằng mắt ở máy local – **không commit**; mặc định TẮT, bật bằng `GOLDEN_PLATFORM=true` |

Cần `alchemist` ≥ 0.14 + Flutter ≥ 3.32 (`textScaler:` từ 0.11, `diffThreshold` từ 0.14; 0.13 sửa anti-aliasing nên ảnh cũ lệch). Ảnh CI không đổi giữa hệ điều hành
nhưng CÓ THỂ lệch giữa kiến trúc CPU/phiên bản Flutter/alchemist → khi nâng Flutter hoặc alchemist, tái sinh ảnh trong một MR riêng và xem diff.

✔ = đã chạy thật (`scripts/flutter_smoke.sh`, Flutter 3.47.8, alchemist 0.14.1) · 📖 = đối chiếu mã nguồn/tài liệu, chưa chạy · ◻ = chưa kiểm chứng.
- ✔ `flutter_test_config.dart` (`GOLDEN_PLATFORM` qua `Platform.environment`, chạy lại 2026-11-17 – xem CHANGELOG kit 1.0.7), `goldenTest` + `GoldenTestGroup` + `GoldenTestScenario`, `--update-goldens` cục bộ và với `CI=true`, tag `golden`, mẫu `.gitignore` (`git check-ignore`: `goldens/ci/` được commit, `goldens/macos/` và `failures/` bị bỏ qua).
- 📖 `GoldenTestScenario.withTextScaleFactor(textScaler:)` (khớp chữ ký trong mã nguồn alchemist 0.14.1, chưa chạy), cả màn hình với `constraints` + `pumpBeforeTest: pumpOnce`, `CiGoldensConfig(diffThreshold:)`.
- ◻ upload artifact `golden-failures` trên CI thật (tên có trong `templates/ci/flutter*.github.yml`).

## Cài đặt (một lần mỗi dự án)
```bash
flutter pub add dev:alchemist
```
`test/flutter_test_config.dart` (Flutter tự chạy file này trước mọi test trong `test/`):
```dart
import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';
import 'package:my_app/theme/app_theme.dart';   // theme của app

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Gate (local `dev check`, CI, nightly) chỉ so ảnh CI. Ảnh platform chỉ để xem bằng mắt: GOLDEN_PLATFORM=true.
  // (Không dựa vào CI=true: `dev check`/`--mode mr` trên máy dev không đặt CI, ảnh platform gitignore nên máy mới clone sẽ đỏ.)
  final platformGoldens = Platform.environment['GOLDEN_PLATFORM'] == 'true';
  return AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      theme: AppTheme.light(),
      platformGoldensConfig: PlatformGoldensConfig(enabled: platformGoldens),
    ),
    run: testMain,
  );
}
```

`dart_test.yaml` ở gốc dự án – khai báo tag `golden` mà Alchemist tự gắn:
```yaml
tags:
  golden:
```
`.gitignore`:
```gitignore
# Alchemist: chỉ commit ảnh CI; ảnh platform + ảnh lỗi là đồ sinh ra trên từng máy
test/**/goldens/**/*.*
test/**/failures/**/*.*
!test/**/goldens/ci/*.*
```

## Viết test
`test/widgets/primary_button_golden_test.dart`:
```dart
import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/widgets/primary_button.dart';

void main() {
  group('PrimaryButton', () {
    goldenTest(
      'hiển thị đúng các trạng thái',
      fileName: 'primary_button',                 // → goldens/ci/primary_button.png
      builder: () => GoldenTestGroup(
        columns: 2,
        children: [
          GoldenTestScenario(name: 'mặc định', child: PrimaryButton(label: 'Lưu', onPressed: () {})),
          GoldenTestScenario(name: 'disabled', child: const PrimaryButton(label: 'Lưu', onPressed: null)),
          GoldenTestScenario(name: 'loading', child: PrimaryButton(label: 'Lưu', loading: true, onPressed: () {})),
          GoldenTestScenario(name: 'chữ rất dài',
              child: PrimaryButton(label: 'Xác nhận và tiếp tục sang bước thanh toán', onPressed: () {})),
          GoldenTestScenario.withTextScaleFactor(
              textScaler: const TextScaler.linear(2), name: 'chữ lớn x2',
              child: PrimaryButton(label: 'Lưu', onPressed: () {})),
        ],
      ),
    );
  });
}
```
Một ảnh = một bảng nhiều trạng thái → review 1 file PNG thay vì 5.

Cả màn hình (kích thước cố định, dữ liệu mẫu):
```dart
goldenTest(
  'màn Home – có dữ liệu',
  fileName: 'home_screen_data',
  constraints: const BoxConstraints.tightFor(width: 390, height: 844),   // iPhone 14/15
  pumpBeforeTest: pumpOnce,             // màn có CircularProgressIndicator/animation lặp → pumpAndSettle không bao giờ xong
  builder: () => HomeScreen(...),   // state THẬT + repository THẬT với dữ liệu từ nguồn thử (như widget test), + Provider/Bloc/l10n
);
```

## Lệnh
| Việc | Lệnh |
|---|---|
| Tạo / cập nhật ảnh sau khi **cố ý** đổi UI | `flutter test --update-goldens --tags golden` (chỉ ảnh CI trong `goldens/ci/` – cái cần commit) |
| Xem bằng mắt với font thật | `GOLDEN_PLATFORM=true flutter test --update-goldens --tags golden` (ảnh `goldens/macos/`…, không commit) |
| Chạy chỉ golden | `flutter test --tags golden` |
| Lặp nhanh, bỏ golden | `flutter test --exclude-tags golden` |

Golden lệch → Flutter ghi `test/**/failures/<tên>_masterImage.png` (ảnh cũ), `_testImage.png` (ảnh mới),
`_isolatedDiff.png` / `_maskedDiff.png` (chỗ khác). CI (ci-init) upload thư mục này thành artifact `golden-failures`;
`dev e2e nightly` liệt kê các file trong báo cáo.

## Quy tắc
- Gate chỉ so ảnh CI. Đỏ ở variant `macOS`/`linux` = đang bật ảnh platform mà thiếu ảnh cục bộ (đặt `GOLDEN_PLATFORM` hoặc config cũ dùng `CI=true`), KHÔNG phải lỗi UI → đừng `--update-goldens` cho xanh.
- **Không bao giờ** chạy `--update-goldens` để cho test xanh khi chưa xem `_isolatedDiff.png`. Đổi UI có chủ đích →
  cập nhật ảnh trong CÙNG MR, reviewer xem diff PNG trong MR. CI không bao giờ chạy `--update-goldens`.
- Golden cho: component dùng chung (button, card, input, empty/error state), màn chính ở các trạng thái
  (loading / rỗng / lỗi / có dữ liệu / chữ dài / chữ lớn / dark mode). Không golden cho mọi màn – ảnh vỡ hàng loạt khi đổi theme.
- Dữ liệu cố định: dữ liệu mẫu qua nguồn dữ liệu thử (repository thật), không phụ thuộc giờ hiện tại trong UI (ngày hiển thị lấy từ dữ liệu mẫu), không gọi API dev trong golden
  (ảnh mạng → `Image.asset` hoặc ảnh lấy từ máy chủ thử cục bộ), locale cố định.
- Widget cần `MediaQuery`/`Theme`/l10n → bọc như widget test (Alchemist đã có `MaterialApp` + theme từ config).
- Ảnh CI che chữ bằng khối màu → **không** kiểm được nội dung text; text kiểm bằng widget test (`find.text`).
- Giữ `diffThreshold` = 0 (mặc định). Chỉ nới (vd. `CiGoldensConfig(diffThreshold: 0.001)`) khi đã chứng minh lệch do
  render, không do code.
