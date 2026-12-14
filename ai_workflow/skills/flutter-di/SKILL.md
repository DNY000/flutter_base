---
name: flutter-di
description: Dependency injection Flutter – theo cơ chế dự án đang dùng (Riverpod provider, get_it, get_it + injectable, constructor injection thủ công), đăng ký singleton/factory/lazy, scope theo phiên đăng nhập, test chỉ đổi cấu hình I/O (không fake lớp app), tránh service locator rải rác trong widget. Dùng khi thêm service/repository/dependency, lỗi GetIt báo đối tượng chưa đăng ký, đăng ký trùng, logout không reset, test không đổi được cấu hình I/O.
---

# Flutter DI (dependency injection)

Nguồn: pub.dev `get_it`, `injectable`, riverpod.dev; ví dụ ✔ chạy thật Flutter 3.47.8, get_it 9.x + injectable 3.x (2026-11-11).
**Quy tắc số 1: dùng cơ chế DI ĐANG có của dự án** – Riverpod thì dùng provider, không thêm get_it "cho tiện".

## 1. Nhận diện
Đọc `CLAUDE.md` mục "Kiến trúc dự án" – dòng `- DI:` (khoá `di` trong `devtools.project.json`: state | get_it | injectable). Có rồi thì theo đó; chưa có mới dò:
```bash
grep -nE "^\s+(get_it|injectable|injectable_generator|flutter_riverpod|riverpod|provider|flutter_bloc):" pubspec.yaml
grep -rn "GetIt.I\|getIt<\|getIt\.\|@injectable\|@LazySingleton\|@singleton\|@InjectableInit" lib | head
```
Đọc nơi khởi tạo (`configureDependencies`, `ProviderScope`, `MultiProvider`) và **một feature mẫu** rồi viết theo đúng mẫu đó.

## 2. Chọn cơ chế (chỉ khi dự án chưa có)
| Dự án dùng | DI nên là |
|---|---|
| Riverpod | provider (`Provider`/`@riverpod`); trong test chỉ override CẤU HÌNH ranh giới I/O (`baseUrl`, thư mục tạm) bằng `ProviderScope(overrides: …)` |
| Bloc/Provider | constructor injection + `RepositoryProvider`/`Provider`; get_it nếu cần locator toàn app |
| Nhiều lớp thuần Dart (không phụ thuộc widget) | get_it (+ injectable nếu muốn sinh mã, skill `flutter-codegen`) |

## 3. Quy tắc bắt buộc
| Chủ đề | Quy tắc |
|---|---|
| Constructor | Dependency vào qua **constructor**; chỉ điểm "composition root" (main/module DI) mới gọi `getIt<T>()`. Widget/domain gọi locator rải rác = khó test |
| Đăng ký theo vòng đời | `registerLazySingleton` cho service không trạng thái (client, repository); `registerFactory` cho thứ có trạng thái theo màn (cubit/viewmodel); singleton thật chỉ cho thứ toàn app |
| Interface | Đăng ký theo **kiểu trừu tượng** (`AuthRepository`, `TokenStore`), triển khai thật gắn ở một chỗ – test dùng bản THẬT, chỉ đổi cấu hình ranh giới I/O (`flutter-testing` → `rule-real-stack.md`; `Fake`/`Mock` lớp app bị TS009) |
| Phiên đăng nhập | Thứ gắn với user (repository có token/cache user) đăng ký trong **scope** (`pushNewScope`/`popScope` hoặc provider tự dispose) và huỷ khi logout – không để dữ liệu user cũ sống sang user mới |
| Thứ tự | Async khởi tạo (`registerSingletonAsync`/`await getIt.allReady()`) xong **trước** `runApp`; không phụ thuộc vòng (A↔B) – tách interface |
| Đăng ký trùng | `reset()`/`allowReassignment` chỉ dùng trong test; production đăng ký một lần (lỗi "already registered" = gọi `configure` hai lần, vd. hot restart/test) |
| Môi trường | dev/staging/prod: `@Environment`/`init(environment:)` hoặc module riêng; không `if (kDebugMode)` trong từng service |
| Secret | Không đặt secret trong `@Named`/hằng DI; đọc từ cấu hình/flavor (skill `flutter-security`; `flutter-flavors` nếu dự án có) |
| Rò rỉ | Singleton giữ `BuildContext`/stream không huỷ = rò rỉ; đăng ký `dispose:` cho thứ cần đóng |

## 4. Test
- Mỗi test: dựng dependency mới (không dùng chung singleton giữa test); get_it: `setUp` gọi `getIt.reset()` rồi đăng ký lại đồ thị THẬT, chỉ CẤU HÌNH ranh giới I/O khác (`ApiConfig(baseUrl: resolveApiBaseUrl())`, thư mục tạm); `tearDown(getIt.reset)`. KHÔNG đăng ký `Fake`/`Mock` của repository/service app.
- Riverpod: `ProviderContainer(overrides: [apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())])` (dòng kèm `// real-stack: ignore <lý do>`); repository/notifier giữ bản thật, dữ liệu do `TestApiServer` trả.
- Giờ: abstraction `Clock` (mẫu `references/patterns.md`) là ranh giới thời gian – test được thay bản giờ cố định (`FixedClock implements Clock`, TS009 không báo) hoặc tua bằng `fakeAsync`/`package:clock` (`flutter-testing` → `rule-real-stack.md`).
- Một test kiểm "composition root" đủ: gọi `configureDependencies()` rồi resolve các kiểu gốc – bắt "Object not registered" sớm (mẫu bên dưới).

Mẫu (get_it + injectable, scope phiên, test composition root) → [references/patterns.md](references/patterns.md).

## Xong khi
- [ ] Dependency mới đăng ký ở composition root theo interface; không gọi `getIt<T>()` trong widget/domain.
- [ ] Test composition root resolve được kiểu mới; test dùng bản thật (chỉ đổi cấu hình I/O), `reset` trong `tearDown`.
- [ ] Thứ gắn với phiên đăng nhập bị huỷ khi logout (đã `await`).
