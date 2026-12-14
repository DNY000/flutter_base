# Firebase Storage · Cloud Functions · Realtime Database

Trạng thái: ✔ = đã `flutter analyze` sạch với Flutter 3.47.8 và `firebase_storage`/`cloud_functions`/`firebase_database` bản mới nhất lúc viết (2026-11-11);
◻ = chưa chạy với backend thật (cần dự án Firebase/emulator). Chỉ dùng module nào dự án đã có trong `pubspec.yaml`.

## Storage ✔ (biên dịch) ◻ (chạy thật)
```dart
Future<String> uploadAvatar(String uid, File f) async {
  final ref = FirebaseStorage.instance.ref('users/$uid/avatar.jpg');   // đường dẫn theo uid → rules theo uid
  final task = ref.putFile(f, SettableMetadata(contentType: 'image/jpeg'));
  task.snapshotEvents.listen((s) => s.bytesTransferred / s.totalBytes); // tiến trình 0..1
  await task;                                                           // ném FirebaseException nếu lỗi/huỷ
  return ref.getDownloadURL();
}
```
- **Rules là hàng rào duy nhất**: mặc định test mode (`allow read, write: if true`) hết hạn / lộ dữ liệu. Giới hạn theo `request.auth.uid`,
  `request.resource.size < 5 * 1024 * 1024`, `request.resource.contentType.matches('image/.*')`.
- Nén/resize ảnh **trước** khi upload (không upload ảnh gốc 12MP); đặt `contentType` rõ ràng.
- Huỷ khi rời màn: `task.cancel()`; xử lý `FirebaseException.code`: `canceled`, `unauthorized`, `object-not-found`, `quota-exceeded`, `retry-limit-exceeded`.
- Lưu **đường dẫn** (`users/$uid/avatar.jpg`) trong Firestore, không lưu URL có token (URL đổi khi xoá/tạo lại). Cache ảnh bằng lớp cache ảnh của dự án.
- Xoá tài khoản → xoá luôn thư mục `users/$uid/` (App Store 5.1.1(v) yêu cầu xoá dữ liệu) – `listAll()` rồi `delete()` từng file, hoặc Cloud Function.
- Web: không có `dart:io` `File` → dùng `putData(Uint8List)`.

## Cloud Functions (callable) ✔ (biên dịch) ◻ (chạy thật)
```dart
Future<Map<String, dynamic>> callFn(String name, Map<String, dynamic> data) async {
  final res = await FirebaseFunctions.instanceFor(region: 'asia-southeast1')   // PHẢI khớp region khi deploy
      .httpsCallable(name, options: HttpsCallableOptions(timeout: const Duration(seconds: 15)))
      .call<Map<String, dynamic>>(data);
  return res.data;
}
```
- Region mặc định của client là `us-central1`; function deploy region khác mà quên `instanceFor(region:)` → lỗi `not-found`.
- Callable tự gắn Auth token + App Check token; **kiểm quyền bên server** (`request.auth`), client không phải nguồn tin cậy.
- Lỗi: `FirebaseFunctionsException.code` (`unauthenticated`, `permission-denied`, `invalid-argument`, `deadline-exceeded`, `resource-exhausted`…) → map sang `AppException` (skill `flutter-error-handling`), không để lộ `message` thô ra UI.
- Hợp đồng dữ liệu: field gửi/nhận đối chiếu mã function (skill `flutter-networking` §3). Không retry tự động hàm không idempotent (thanh toán, tạo đơn).
- Emulator: `FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001)` (Android emulator dùng `10.0.2.2`).

## Realtime Database ✔ (biên dịch) ◻ (chạy thật)
```dart
Stream<Object?> watchPresence(String uid) =>
    FirebaseDatabase.instance.ref('presence/$uid').onValue.map((e) => e.snapshot.value);
```
- Dùng khi cần **độ trễ thấp / presence / dữ liệu nhỏ**; dữ liệu có quan hệ, query phức tạp → Firestore.
- Cây JSON phẳng, tránh lồng sâu (đọc một nút kéo cả cây con). Query chỉ lọc/sắp một khoá: `orderByChild` + `.indexOn` trong rules, thiếu index → cảnh báo và tải cả nút.
- Bật offline: `FirebaseDatabase.instance.setPersistenceEnabled(true)` (chỉ mobile, gọi **trước** mọi thao tác); presence: `ref.onDisconnect().set(...)`.
- Huỷ `StreamSubscription` khi rời màn; ngoài ra mọi listener là băng thông tính tiền.
- Rules: mặc định phải đóng; `.read`/`.write` theo `auth.uid`; `.validate` kiểm kiểu/độ dài.

## Test
Test: Emulator xem [testing-and-emulator.md](testing-and-emulator.md) (Storage/Functions có emulator; RTDB cũng có). Không mock `AvatarStorage`/`PresenceSource`: chạy lớp thật trỏ emulator hoặc project dev.
