---
name: flutter-test-review
description: Review test Flutter vừa viết bằng LỆNH và quét grep chứ không chỉ đọc bằng mắt – dev test run, dev e2e lint, dev check, quét vi phạm (fake/mock lớp lib/ TS009, chờ cố định, skip không lý do, assert yếu, hardcode chữ, hideKeyboard, tag wip, dọn dẹp sai chỗ), đối chiếu từng test với case nguồn, xuất scorecard ĐẠT / CẦN SỬA. Dùng trước khi bàn giao test, khi review MR có test, sau mỗi lô viết từ case sheet.
---

# Review test – bằng lệnh, đối chiếu nguồn, có scorecard

Mục tiêu bắt buộc: (1) **khớp 100% nghiệp vụ gốc** (AC/test case), không viết sơ sài cho xanh; (2) **kiểm bằng lệnh**, không chỉ đọc; (3) **assert đủ sâu** – không chỉ "không crash".
Nền: `flutter-test-case-design` (bẫy cần phán đoán lúc thiết kế), `flutter-test-from-cases` (lô case), `flutter-testing` (quy định tầng), `docs/ai/auto-test-overview.md`.
Phạm vi: chỉ báo test **sai hoặc pass oan** (đúng/sai, bỏ sót, trùng tầng); bỏ qua style. Người viết test không nên tự chấm điểm cuối – nếu có thể, giao một phiên/agent khác chạy skill này.

## A. Lệnh bắt buộc (không phát sinh lỗi mới)
- Dart: `dev test run <file|thư mục>` (nhanh) rồi `dev test run --mode mr` (coverage + thứ tự ngẫu nhiên); `flutter analyze`.
- Maestro: `dev e2e lint` (thiếu `appId`/`tags`, `hideKeyboard`, toạ độ, `id:` không có trong `lib/`, `TEST_CASES.md` lệch flow/trùng mã).
- Tổng: `dev check` (gồm test-lint TS001–TS009: setUp ngoài group, chờ thật, `skip` không lý do, file không assert, **TS009 fake/mock/stub lớp `lib/`**…). TS009 báo → CẦN SỬA (chỉ bỏ qua bằng `// real-stack: ignore <lý do ≥ 8 ký tự>` có lý do thật).
- Riêng lint, sửa nhanh trước khi commit: `dev test lint` (dòng mới thêm) · `dev test lint --all` (cả file cũ). TS003 FAIL cả `solo: true`. TS009 bắt cả mockito codegen (`@GenerateMocks`/`@GenerateNiceMocks`, `when(repo.x())`, `verify(…)`, `MockX(…)`) nhưng mặc định chỉ WARN – vẫn xử lý như CẦN SỬA.
- **Lint KHÔNG bắt** (✔ đã chạy: 0 phát hiện): assert yếu/tautological (`expect(true, isTrue)`, `expect(r, r)`, `isNotNull` đứng một mình), `retry:`, override xuống dòng khác (`.overrideWith` tách dòng) – chỉ có bảng grep B và B2 dưới đây. TS009 đã bắt `class X extends <lớp lib/>` và `overrideWithBuild/overrideWith2`.

## B. Quét bằng grep (Grep tool trên thư mục test vừa viết; code mới không được vi phạm)
| # | Tìm | Vì sao | Cách xử lý |
|---|---|---|---|
| 0 | `extends Mock`, `Fake`, `MockClient(`/mock Dio (HTTP giả – KHÔNG miễn được bằng `real-stack: ignore`; đọc kỹ lý do ghi ở comment, lý do sai là vi phạm), `MockCubit`, `MockBloc`, `whenListen`, `when(() =>`, `overrideWith`/`overrideWithValue` provider logic, `emit(` gọi từ test | thay lớp `lib/` / ép state → không chạy code thật (`flutter-testing` → `references/rule-real-stack.md`) | **CẦN SỬA**: bỏ lớp giả, để nguồn dữ liệu (`TestApiServer`/API dev) tạo tình huống (TS009). Ngoại lệ: `overrideWithValue` chỉ đổi cấu hình I/O (`baseUrl`, thư mục tạm) là hợp lệ nếu có `// real-stack: ignore <lý do>` ngay trên dòng đó |
| 1 | `Future.delayed(`, `sleep(` trong `test/`, `integration_test/`, `patrol_test/`; so `DateTime.now()` với giờ cố định | chờ cứng/giờ cố định → flaky | `Future.delayed` ngoài `fakeAsync` → tua bằng `fakeAsync`+`elapse`/`pump(Duration)`/`withClock` hoặc poll theo điều kiện có timeout (TS002); `DateTime.now()` so giờ cố định → `clock.now()`/giờ inject, hoặc assert theo quan hệ. `fakeAsync`/`withClock` KHÔNG phải vi phạm (được phép từ 2026-11-13) – chỉ soát: không bọc HTTP thật trong `fakeAsync` |
| 2 | `skip:`, `@Skip`, `solo: true` | test bị tắt/lọc im lặng (`solo` làm cả suite vẫn "All tests passed!") | bỏ `solo`; `skip` phải kèm lý do (TS003 bắt cả hai) |
| 3 | `isNotNull`, `findsWidgets`, `isA<` đứng một mình; `expect(true, isTrue)`; `expect(x, x)` cùng biểu thức hai vế; `retry:` | assert yếu/tautological, che flaky – **lint chưa bắt, chỉ grep** (TS005 chỉ bắt test KHÔNG có `expect`) | giá trị/số lượng cụ thể tính tay từ AC; bỏ `retry` |
| 4 | Chuỗi hiển thị cứng (`find.text('Đăng nhập')`) | vỡ khi đổi copy/ngôn ngữ | l10n hoặc `find.bySemanticsIdentifier` |
| 5 | `find.byKey(` / `$(#key)` trong test dùng chung id với Maestro | Maestro không thấy `Key` | chỉ vấn đề khi dự án có Maestro: id `Semantics` cùng nguồn; test Dart thuần dùng `Key` được |
| 6 | `hideKeyboard`, `point:`, `sleep`/chờ cứng, `retry` trong `.maestro/` | lỗi iOS / mong manh / che flaky | `pressKey: Enter`, `id:`, `extendedWaitUntil`, bỏ retry |
| 7 | `tags:` có `wip` | tag tạm quên gỡ | **phải rỗng khi bàn giao** |
| 8 | Dọn dẹp ở **cuối thân test** (xoá dữ liệu sau assert) | assert trên fail thì dòng dọn không chạy → dữ liệu mồ côi | `tearDown`/`addTearDown`; lưu id ngay sau khi tạo |
| 9 | Tên dữ liệu cố định (`'Test User'`) khi tạo qua API/UI | trùng ở lần chạy sau | hậu tố thời gian / `scripts/unique.js` |
| 10 | `if (…isVisible…)` hoặc rẽ nhánh trong thân test | test không tất định | đóng gói vào helper có tên rõ nghĩa; Patrol: chỉ rẽ nhánh hộp thoại quyền |
| 11 | `pumpAndSettle` khi màn có indicator/animation vô hạn | treo | `pump(Duration)` / `pumpUntil` (`test/helpers/wait_until.dart`) |
| 12 | `FlutterError.onError =` / nuốt lỗi trong test | giấu lỗi thật (G-024) | `runZonedGuarded` có lọc chính xác |
| 13 | Tên test chứa `/` | Patrol iOS lỗi (G-025) | bỏ `/` |
| 14 | URL backend/tài khoản thật, secret trong test | rủi ro dữ liệu thật | chốt chặn URL, `E2E_VAR_*` |

## B2. Thử phá (mutation tay) – bằng chứng test thật sự bắt được lỗi
Test viết SAU code dễ chỉ chụp lại hành vi hiện tại (pass oan). Với mỗi file test mới chọn ≤ 3 dòng logic `lib/` mà test đó nói là kiểm (đảo `>`/`>=`, bỏ nhánh lỗi/`emit(error)`, đổi hằng): ghi `git diff --stat -- lib/` → sửa bằng Edit (nhớ nguyên văn cũ) → chạy lại ĐÚNG file test → **PHẢI đỏ**. Hoàn nguyên bằng Edit ngược về đúng nguyên văn (hoặc `cp` từ bản backup nếu được phép), rồi `git diff --stat -- lib/` phải GIỐNG HỆT lúc trước khi phá (code đã commit hết thì phải rỗng).
Mutant sống sót (test vẫn xanh) = **CẦN SỬA** (assert thiếu/yếu), trừ khi chứng minh mutant tương đương (đổi không đổi hành vi). Không tìm được dòng để phá = test không gắn với logic nào → xem lại có cần test không. Không commit file `lib/` đã phá.

## C. Đối chiếu thủ công (mỗi test một dòng)
| Hạng mục | Đạt khi |
|---|---|
| Nguồn | tên có `<ID>:`; step/expected khớp 100% case nguồn; **không bịa step** |
| Tầng | đúng tầng thấp nhất kiểm được; không trùng kịch bản tầng cao khác |
| Assert đủ lớp | trạng thái UI + dữ liệu/điều hướng đích (+ lỗi hiển thị); phủ định đã thử làm fail (G-027) |
| Dữ liệu & vòng đời | dữ liệu duy nhất; arrange qua API/dữ liệu thử (code thật); dọn trong `tearDown`; mọi controller/stream đóng |
| Id | có trong `lib/`; đúng quy ước; không đổi id đang dùng |
| Chạy code thật | không Fake/Mock/stub/state giả cho lớp `lib/`; trạng thái loading/empty/error do nguồn dữ liệu tạo; mạng = API dev/máy chủ thử (tag `network`); thời gian được điều khiển (`fakeAsync`/`clock`/`pump(Duration)`) hoặc chờ điều kiện. **Vi phạm = CẦN SỬA** |
| Tất định | chạy 2 lần + `--test-randomize-ordering-seed=random` cùng kết quả |
| Vị trí & sổ | nối tiếp file của tính năng; flow có dòng ở `TEST_CASES.md` với tag đúng |
| Git | không lọt `.env`, token, `.devtools/`, ảnh/video bằng chứng, `build/` |

## D. Scorecard (dán vào báo cáo / mô tả MR)
```markdown
### Test review: <tính năng> (<ngày>)
| Hạng mục | Kết quả | Ghi chú |
|---|---|---|
| Lệnh (A): dev test · dev e2e lint · dev check | PASS/FAIL | |
| Quét grep (B) | PASS/FAIL | số mục vi phạm |
| Thử phá (B2): mutant bị test bắt | PASS/FAIL | x/y mutant đỏ; mutant sống sót ở file:dòng |
| Khớp case nguồn (từng ID) | PASS/FAIL | ID lệch: |
| Assert đủ lớp | PASS/FAIL | |
| Chạy code thật (TS009 + grep mục 0) | PASS/FAIL | số vi phạm |
| Dữ liệu + dọn dẹp | PASS/FAIL | |
| Chạy 2 lần / thứ tự ngẫu nhiên | PASS/FAIL | x/y pass |
Kết luận: ĐẠT / CẦN SỬA
```
Báo kèm **bảng đánh giá cho từng Test ID**: ID · tầng · kết quả · điểm cần sửa.

## Kiểm tra xong
- [ ] Không còn vi phạm "chạy code thật" (mục 0 + TS009). · [ ] Đã chạy lệnh ở A (không phát sinh lỗi mới) và quét B (mục 7 rỗng khi bàn giao). · [ ] Đã thử phá B2 và `lib/` đã hoàn nguyên đúng. · [ ] Từng test đối chiếu nguồn ở C.
- [ ] Không tự sửa kỳ vọng cho xanh; điểm CẦN SỬA nêu `file:dòng`. · [ ] Scorecard đã điền; việc chưa chạy được ghi rõ "chưa chạy".
