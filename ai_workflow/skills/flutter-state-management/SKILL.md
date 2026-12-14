---
name: flutter-state-management
description: State management Flutter theo từng thư viện (Provider/ChangeNotifier, Riverpod 2.x/3.x, Bloc/Cubit) – thiết kế state, đọc/ghi đúng, giảm rebuild, async và lỗi, side effect (navigate/snackbar), dispose; tự nhận diện thư viện dự án rồi đọc ghi chú tương ứng. Dùng khi viết/sửa provider/notifier/cubit/bloc, widget rebuild thừa hoặc không cập nhật, lỗi ProviderNotFoundException. (Test cho state → flutter-testing)
---

# Flutter state management

**Quy tắc số 1: dùng thư viện và pattern dự án ĐANG dùng** (CLAUDE.md → "State management"). Không thêm thư viện state
mới, không migrate Provider → Riverpod/Bloc trong task feature. Dự án trộn nhiều thư viện → theo thư viện của feature đang sửa.

## 1. Nhận diện (làm trước)
```bash
grep -nE "^\s+(provider|flutter_riverpod|hooks_riverpod|riverpod_annotation|flutter_bloc|bloc|get|mobx):" pubspec.yaml
grep -nE "^  (provider|flutter_riverpod|riverpod|flutter_bloc|bloc):" -A2 pubspec.lock | grep version   # version thật
```
| Có trong pubspec | Đọc ghi chú |
|---|---|
| `provider` | [references/provider.md](references/provider.md) |
| `flutter_riverpod` / `hooks_riverpod` / `riverpod_annotation` | [references/riverpod.md](references/riverpod.md) (chú ý 2.x khác 3.x) |
| `flutter_bloc` / `bloc` | [references/bloc-cubit.md](references/bloc-cubit.md) |
| `get`, `mobx`, khác | Theo convention code hiện có; áp dụng nguyên tắc chung bên dưới |

## 2. Nguyên tắc chung (mọi thư viện)
- **State bất biến**: class `final` field + `copyWith` (+ `==`/Equatable khi thư viện so sánh state). Không mutate list/map
  trong state rồi phát lại cùng instance – UI sẽ không rebuild (Bloc/Riverpod) hoặc rebuild sai (Selector).
- **Một nguồn sự thật**: dữ liệu ở repository/state, widget không giữ bản sao lệch nhau.
- **Trạng thái async đầy đủ**: initial / loading / data / empty / error (+ refreshing). Không nuốt lỗi.
- **Không giữ `BuildContext`** trong state; không gọi `Navigator`/`ScaffoldMessenger` từ state – phát sự kiện/trạng thái,
  UI tự xử lý side effect qua listener.
- **Side effect không đặt trong `build()`** (gọi API, navigate, show dialog).
- **Chống race**: request mới hơn thắng (bỏ kết quả request cũ), chống double-submit khi đang loading.
- **Sau `await`**: state đã dispose/close chưa? (`mounted`/`_disposed`, `ref.mounted`, `isClosed`); widget: `context.mounted`.
- **Phạm vi**: state của màn hình sống theo màn hình (tự dispose); chỉ dữ liệu thật sự global (user, session, settings) ở cấp app.
- **Rebuild hẹp**: lắng nghe đúng field cần ở widget thấp nhất (xem bảng dưới); giá trị đổi liên tục (timer, progress)
  tách thành state nhỏ riêng.
- **Inject phụ thuộc** (repository/service) để test chạy đồ thị thật với nguồn dữ liệu thử ở ranh giới I/O – không gọi singleton trực tiếp trong state mới.

## 3. Bảng tương đương API
| Việc | Provider | Riverpod | Bloc/Cubit |
|---|---|---|---|
| Đọc 1 lần trong callback | `context.read<T>()` | `ref.read(p)` / `ref.read(p.notifier)` | `context.read<C>()` |
| Lắng nghe → rebuild | `context.watch<T>()` / `Consumer<T>` | `ref.watch(p)` | `context.watch<C>()` / `BlocBuilder` |
| Chỉ 1 field | `context.select((T s) => s.x)` / `Selector` | `ref.watch(p.select((s) => s.x))` | `context.select((C c) => c.state.x)` / `BlocSelector` |
| Side effect (navigate, snackbar) | `addListener` trong State / kiểm tra sau `await` | `ref.listen(p, (prev, next) {...})` trong build | `BlocListener` / `BlocConsumer` (`listenWhen`) |
| Tự dispose theo màn hình | `ChangeNotifierProvider(create:)` đặt ở route | `autoDispose` (mặc định khi codegen) | `BlocProvider(create:)` đặt ở route |
| Truyền instance có sẵn | `ChangeNotifierProvider.value` | `ProviderScope(overrides:)` | `BlocProvider.value` |
| DI repository | `Provider`/`ProxyProvider` | provider thường | `RepositoryProvider` |
| Unit test | notifier + repository thật (nguồn dữ liệu thử) | `ProviderContainer` thật (chỉ cấu hình I/O) | `blocTest` (package bloc_test) |

## 4. Lỗi hay gặp → xem đâu
| Thông báo / hiện tượng | Nguyên nhân thường gặp | Ghi chú |
|---|---|---|
| `Could not find the correct Provider<T> above this Widget` | context nằm trên Provider, hoặc route mới (dialog/push) không thấy provider đặt trong route cũ | provider.md §Lỗi |
| `No ProviderScope found` | thiếu `ProviderScope` bọc `runApp` / widget test | riverpod.md §Lỗi |
| `BlocProvider.of() called with a context that does not contain a ...` | như trên, với Bloc | bloc-cubit.md §Lỗi |
| `A ... was used after being disposed` / `Cannot emit new states after calling close` | async xong sau khi màn hình đã đóng | từng file §Async |
| `setState() or markNeedsBuild() called during build` | `notifyListeners`/`emit`/sửa provider ngay trong build/initState đồng bộ | từng file §Lỗi |
| UI không cập nhật dù đã đổi dữ liệu | mutate tại chỗ, `==`/props thiếu field, dùng `read` thay vì `watch` | từng file §State |
| Rebuild cả màn hình mỗi giây | timer/stream notify trên state lớn | skill `flutter-performance` §A |

## 5. Khi viết state mới – checklist
- [ ] Đúng thư viện và cấu trúc thư mục như feature bên cạnh?
- [ ] State bất biến, có đủ loading/empty/error?
- [ ] Phụ thuộc inject được, có unit test cho logic (success, error, empty, race/double-submit)?
- [ ] Widget lắng nghe hẹp nhất có thể; side effect qua listener?
- [ ] Dispose/close đúng; kiểm tra mounted/closed sau `await`?
