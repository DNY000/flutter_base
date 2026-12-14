---
name: flutter-offline-storage
description: Lưu trữ cục bộ/offline cho Flutter – chọn kho đúng việc (shared_preferences, flutter_secure_storage cho secret, drift, hive_ce, isar_community; ưu tiên cái dự án đang dùng), migration schema có test, tách dữ liệu theo user và xoá khi logout, invalidate cache, hàng đợi offline + đồng bộ + xung đột. Dùng khi lưu dữ liệu xuống máy, đổi schema đã lưu, crash sau cập nhật vì dữ liệu cũ, logout vẫn thấy dữ liệu cũ.
---

# Flutter offline storage

Nguồn: pub.dev `shared_preferences`, `flutter_secure_storage`, `drift` (drift.simonbinder.eu – Migrations, Testing), `hive_ce`,
`isar_community`, docs.flutter.dev/app-architecture/design-patterns/offline-first.
**Quy tắc số 1: dùng kho dự án ĐANG dùng cho đúng loại dữ liệu đó.** Không thêm DB thứ hai (đã có drift thì không thêm hive_ce cho
"một bảng nhỏ"). Chọn thư viện mới chỉ khi dự án chưa có kho cho nhu cầu đó – theo `flutter-architecture/references/libraries.md`.

## 1. Nhận diện trước
```bash
grep -nE "^\s+(shared_preferences|flutter_secure_storage|drift|drift_dev|sqflite|hive|hive_ce|hive_flutter|hive_ce_flutter|isar|isar_community|objectbox|sqlcipher_flutter_libs|path_provider):" pubspec.yaml
grep -rnE "schemaVersion|MigrationStrategy|onUpgrade|Hive\.openBox|registerAdapter|Isar\.open" lib | head
grep -rnE "logout|signOut|clearAll|deleteAll" lib | head                 # hiện xoá dữ liệu thế nào khi logout
ls drift_schemas test/**/migration* 2>/dev/null
```
Đọc lớp service/repository bọc kho (vd. `LocalStorageService`, `AppDatabase`) và luồng logout trước khi thêm gì.

## 2. Chọn kho
| Dữ liệu | Kho | Không dùng |
|---|---|---|
| Token, refresh token, khoá mã hoá, PIN | `flutter_secure_storage` (Keychain/Keystore) | prefs, Hive thường, file |
| Cờ, cài đặt nhỏ (theme, đã xem onboarding) | `shared_preferences` (`SharedPreferencesAsync` / `SharedPreferencesWithCache` cho code mới) | Danh sách lớn, dữ liệu nhạy cảm |
| Dữ liệu quan hệ, truy vấn/lọc/sắp xếp, offline-first, stream | `drift` (SQLite) | — |
| Object/key-value nhanh, không truy vấn phức tạp | `hive_ce` (dự án đang dùng) | `hive` gốc cho code mới (ngừng cập nhật) |
| Object DB có index | `isar_community` (dự án đang dùng) | `isar` gốc cho dự án mới |
| File lớn (ảnh, PDF tải về) | File trong thư mục app (`path_provider`), metadata trong DB | Blob trong prefs/DB |
Mọi kho đi qua **một service/repository** inject được – widget/state không gọi plugin trực tiếp (test chạy service THẬT trên kho tạm: DB in-memory/thư mục tạm/`setMockInitialValues`, không fake storage – `flutter-testing` → `references/rule-real-stack.md`).

## 3. Migration schema (bắt buộc khi đổi cấu trúc đã lưu)
Người dùng đang có dữ liệu bản cũ – đổi schema mà không migration = crash hoặc mất dữ liệu sau khi cập nhật app.
| Kho | Cách |
|---|---|
| drift | Tăng `schemaVersion`; `MigrationStrategy(onUpgrade: …)` (drift có `stepByStep` sinh từ schema đã lưu); lưu schema mỗi version + test migration |
| sqflite | `version` + `onUpgrade(db, old, new)` chạy từng bước `old → new` |
| hive_ce | Không có schema: thêm field với `HiveField` index MỚI, có giá trị mặc định; **không đổi/tái dùng index**; đổi kiểu → field mới + chuyển dữ liệu |
| isar_community | Thêm field/collection tự tương thích; đổi tên/kiểu = mất dữ liệu field đó → chuyển dữ liệu tay |
| prefs | Đổi key/định dạng → đọc key cũ, ghi key mới, xoá key cũ (một lần, có cờ version) |
Mẫu drift (schema dump, `stepByStep`, test migration bằng `SchemaVerifier`) → [references/drift-and-sync.md](references/drift-and-sync.md).
- Migration chỉ thêm, không sửa migration đã phát hành. Không tự xoá DB "cho nhanh" trừ dữ liệu chỉ là cache tải lại được (ghi rõ).

## 4. Tách theo user & logout
- Dữ liệu của tài khoản (đơn hàng, nháp, cache API) gắn user: DB riêng theo user id (`app_<userId>.sqlite`) **hoặc** cột `userId` ở mọi bảng và
  luôn lọc theo nó. Cài đặt máy (theme, ngôn ngữ) không gắn user.
- Logout (một hàm duy nhất, gọi từ mọi đường: bấm logout, refresh token lỗi, xoá tài khoản):
  xoá token secure storage → huỷ hàng đợi sync của user → đóng + xoá/clear DB của user → xoá key prefs của user → xoá cache ảnh/file của user
  → reset state trong bộ nhớ (provider/cubit singleton) → về màn login.
- iOS: Keychain **còn sau khi gỡ app** → lần chạy đầu sau khi cài lại (cờ trong prefs chưa có) thì xoá secure storage, tránh "tự đăng nhập" bằng token cũ.

## 5. Cache & invalidate
- Mỗi bản ghi cache có `fetchedAt`; chính sách (network-first / stale-while-revalidate / cache-only khi offline) theo skill `flutter-networking` §4.
- Tạo/sửa/xoá thành công → cập nhật hoặc xoá bản ghi cache liên quan ngay (không chờ TTL). Đổi định dạng model cache → tăng version cache và bỏ cache cũ.
- Đọc cache không được chặn UI: hiển thị cache trước, làm mới sau, có chỉ báo "dữ liệu có thể cũ" nếu nghiệp vụ cần.

## 6. Offline queue & đồng bộ
Thao tác ghi khi offline → **outbox** (bảng/box): `id` (UUID tạo ở client, dùng làm idempotency key), loại thao tác, payload, `createdAt`,
`attempts`, `status`. Xử lý khi có mạng/app resume, theo thứ tự, backoff, giới hạn số lần; lỗi 4xx nghiệp vụ → dừng item đó và báo người dùng.
| Xung đột | Chính sách (phải được AC/BA chốt) |
|---|---|
| Dữ liệu chỉ một người sửa (hồ sơ, nháp) | Last-write-wins theo `updatedAt` server |
| Nhiều người/nhiều máy sửa cùng bản ghi | Version/ETag: server trả 409 → tải bản mới, cho người dùng chọn hoặc gộp theo field |
| Số lượng/tồn kho/tiền | Server quyết định; client không tự cộng trừ offline |
Chi tiết mẫu outbox + test → references.

## 7. Mã hoá
- Secret: chỉ secure storage. DB chứa dữ liệu nhạy cảm (sức khoẻ, tài chính) → mã hoá: drift + SQLCipher (`sqlcipher_flutter_libs`),
  Hive `HiveAesCipher` – khoá sinh ngẫu nhiên, lưu trong secure storage, không hardcode. Đổi sang DB mã hoá = migration dữ liệu (MR riêng).
- Không log nội dung DB/prefs; không đặt file nhạy cảm vào thư mục chia sẻ/ngoài (skill `flutter-security`).

## 8. Lỗi kinh điển
- Đổi model Hive/Isar hoặc bảng drift mà không migration → crash khi người dùng cập nhật app.
- Logout chỉ xoá token → tài khoản sau thấy đơn hàng/nháp của tài khoản trước.
- Mở DB/box nhiều lần (mỗi màn hình một instance) → khoá file, dữ liệu lệch; DB phải là một instance dùng chung.
- I/O lớn trên isolate UI (đọc/ghi nhiều MB, JSON lớn) → jank; drift có thể chạy ở background isolate, JSON lớn parse bằng `Isolate.run`.
- Retry outbox không idempotency key → tạo đơn trùng.
- Dùng `connectivity_plus` làm sự thật "có mạng" → kết quả request mới là sự thật.

## 9. Kiểm chứng
- Unit: repository với kho thật trong bộ nhớ – drift `NativeDatabase.memory()`, Hive thư mục tạm (đóng box trong `tearDown`),
  prefs mock theo README `shared_preferences` (mục Testing); test migration mọi cặp version (drift `SchemaVerifier`).
- Logout: test sau logout mọi kho của user rỗng, đăng nhập user khác không thấy dữ liệu cũ.
- Outbox: offline → ghi → online → gửi đúng 1 lần; lỗi tạm → retry; 409 → nhánh xung đột.
- Luồng "lưu rồi mở lại app": integration_test (bắt buộc theo `flutter-testing`). Lệnh: `flutter test`, `dart run build_runner build --delete-conflicting-outputs` khi đổi schema.

## 10. Checklist
- [ ] Dùng kho dự án đang có, đúng loại dữ liệu; secret chỉ ở secure storage
- [ ] Đổi schema có migration + test migration; không sửa migration đã phát hành
- [ ] Dữ liệu gắn user; logout xoá đủ mọi kho + state trong bộ nhớ
- [ ] Cache có thời điểm, invalidate sau khi ghi
- [ ] Outbox có idempotency key, backoff, chính sách xung đột đã chốt
- [ ] DB một instance; I/O nặng không chạy trên UI isolate
- [ ] Test repository, migration, logout, đồng bộ

## 11. Trong dev auto (không có người)
Thêm cột/field/bảng + migration + test: làm được, ghi RULINGS.md (version cũ → mới). Chính sách xung đột hoặc thời gian sống cache không có trong AC
→ BLOCKED `requirements`. Cần thêm DB mới khi dự án đã có kho khác / đổi kho → BLOCKED `scope`. Thiếu endpoint hỗ trợ idempotency/version → BLOCKED `api`.
