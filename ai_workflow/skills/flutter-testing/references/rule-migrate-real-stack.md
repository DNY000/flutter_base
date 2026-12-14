# Chuyển test cũ sang "chạy code THẬT, chỉ giả DỮ LIỆU"

Dùng khi dự án đã có test dùng Mock/Fake/stub (quy tắc mới: rule-real-stack.md). `dev test lint` (TS009) chỉ xét dòng MỚI THÊM nên không báo test cũ – phải kiểm kê riêng rồi chuyển dần.
✔ = đã chạy · 📖 = từ tài liệu · ◻ = chưa chạy.
Trạng thái: ✔ lệnh kiểm kê (đã chạy trên dự án giả + mẫu kit, có test tự động) · ◻ chưa chạy trên dự án thật nhiều test cũ · ◻ các bước chuyển bên dưới là 📖, chưa thử trên dự án cũ nào.

## 1. Kiểm kê trước
Chạy dev test audit (mặc định top 15; `--top N`, `--root DIR`, `--json` để máy đọc). Báo cáo: tổng file / file vi phạm / tỷ lệ, số chỗ theo loại (Mock lớp lib, Fake lớp lib, MockCubit/MockBloc, whenListen, stub `when(() =>`, registerFallbackValue, overrideWith provider app, Future.delayed cố định), file xếp theo số vi phạm kèm dòng đầu mỗi loại. Chỉ báo cáo, luôn thoát 0, không sửa file. Monorepo: quét từng package.

## 2. Mẫu cũ → cách mới
| Mẫu cũ | Cách mới |
|---|---|
| `MockCubit` + `whenListen` + `emit` giả | Cubit/Bloc THẬT; muốn state loading/empty/error/data thì để nguồn dữ liệu (TestApiServer hoặc API dev) trả tình huống đó, rồi chờ state bằng `blocTest`/`expectLater` |
| Mock repository, `when(() => repo.x()).thenReturn…` | Repository THẬT + dữ liệu thử ở ranh giới I/O (JSON mẫu từ TestApiServer, DB tạm); `registerFallbackValue` không còn cần |
| mockito codegen: `@GenerateMocks`/`@GenerateNiceMocks` + `*.mocks.dart` + `when(repo.x())`/`verify(repo.x())` | Xoá annotation VÀ file sinh `*.mocks.dart`; dùng repository THẬT + nguồn dữ liệu. Lưu ý: `dev test audit`/TS009 bỏ qua file `*.mocks.dart` (file sinh) – chỉ đếm được chỗ khai báo annotation và chỗ dùng `MockX()`/`when(…)`/`verify(…)` trong test, gộp vào loại "Mock lớp lib" (✔ chạy 2026-11-17: 4 chỗ trên một file mẫu); `grep -r "mocks.dart" test/` để kiểm tay |
| `overrideWith` provider logic của app | Chỉ cấu hình ranh giới (baseUrl, thư mục tạm); provider logic dùng bản thật |
| `fakeAsync` / `withClock` / clock giả có sẵn của framework | **GIỮ NGUYÊN** (từ 2026-11-13 được phép; `dev test audit` không còn đếm) – chỉ kiểm lại không bọc HTTP thật trong `fakeAsync` và app đọc giờ qua `clock.now()`/abstraction giờ |
| Lớp clock giả TỰ VIẾT (`FakeClock implements Clock` của app…) | Nếu thay lớp `lib/` bằng bản giả: vẫn là mục "Fake lớp lib" (cấm). Chuyển sang `fakeAsync` + `package:clock`, hoặc thay bản giờ cố định ở ranh giới (inject), không `implements` lớp của app |
| `Future.delayed(Duration(seconds: n))` | Chờ điều kiện, không chờ cố định |
| Fake storage / repository trong bộ nhớ | Storage thật: `setMockInitialValues`, DB in-memory/tạm, thư mục tạm; dọn ở `tearDown` |
| Mock Firebase / `fake_cloud_firestore` | Firebase Emulator (hoặc dự án dev với dữ liệu test riêng) |
| Mock plugin native (channel) | Chỉ đặt handler channel trả dữ liệu mẫu; cần native thật → integration_test/Patrol/Maestro |

## 3. Chuyển MỘT file test an toàn
1. Chạy dev test audit ghi lại mốc; chọn file ít vi phạm nhất (hoặc cả test của một tính năng).
2. GIỮ file cũ chạy được. Chạy một lượt, ghi kết quả (xanh/đỏ, số test).
3. Viết bản mới cạnh nó (tên tạm `<tên>_real_test.dart`), dựng bằng code thật + nguồn dữ liệu; giữ cùng case, cùng kỳ vọng (có nguồn, không chép theo code).
4. Chạy bản mới nhiều lần (không phụ thuộc thứ tự). So với bản cũ: mỗi case cũ có case tương ứng, kết quả giống nhau. Chỗ khác → hiểu vì sao (có thể bản cũ che bug).
5. Mutation nhanh: phá thử logic thật, bản mới phải đỏ.
6. Xoá bản cũ, đổi tên bản mới về tên gốc, chạy dev test audit và `dev test run`; commit riêng từng file/tính năng.
Test ghi dữ liệu lên API dev: tài khoản test riêng, dọn ở `tearDown`, gắn `@Tags(['network'])`.

## 4. Ngoại lệ tạm có hạn
Chưa chuyển kịp hoặc mock đối tượng package NGOÀI ở ranh giới I/O: ghi `// real-stack: ignore <lý do ≥ 8 ký tự>` (cùng dòng hoặc dòng trên; cả file: `// real-stack: ignore-file <lý do>`). Lý do nêu rõ và hạn, ví dụ "chờ API dev có endpoint X, hạn 2026-12-31". Thiếu lý do thì vẫn bị báo. Ngoại lệ được đếm riêng ("đã cho phép") ở báo cáo kiểm kê, nên xem lại định kỳ; hết hạn thì chuyển hoặc xoá.

## 5. Chuyển dần (ratchet)
- Lưu mốc bằng dev test audit --json (file ngoài repo hoặc trong .devtools/). Mỗi MR: tổng số vi phạm KHÔNG tăng; file đã chuyển không được quay lại.
- Dòng mới thêm đã bị TS009 chặn; việc còn lại chỉ là giảm số cũ về 0.
- Thứ tự: file ít vi phạm trước (thắng nhanh), rồi trọn từng tính năng; file nhiều vi phạm nhất để cuối hoặc viết lại.
