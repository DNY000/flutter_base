# Cloud Firestore – mô hình, query, listener, offline, rules

Nguồn (2026-11-06): firebase.google.com/docs/firestore/pricing, /manage-data/enable-offline, /query-data/queries; mã nguồn `cloud_firestore` 7.1.0 +
`cloud_firestore_platform_interface` 8.1.0. Ví dụ repository bên dưới ✔ đã `flutter analyze` xanh (Flutter 3.47.8); ví dụ test bản cũ dùng fake đã bỏ – test theo `testing-and-emulator.md` (◻).

## 1. Mô hình dữ liệu
- **Thiết kế theo truy vấn**: liệt kê màn hình cần đọc gì, sắp xếp/lọc theo gì → rồi mới chọn cấu trúc. Firestore không có join.
- Document ≤ 1 MiB ◻ (kiểm lại ở docs quotas khi cần), tránh array tăng vô hạn → dùng subcollection. Dữ liệu hay đọc cùng nhau thì **denormalize** (lưu thêm `authorName` trong post) và chấp nhận phải cập nhật nhiều chỗ (batch/Cloud Function).
- `collection group` (cùng tên subcollection ở nhiều nơi) cần bật index riêng 📖.
- ID: để Firestore sinh (`add`) trừ khi cần ID tự nhiên (`users/{uid}`). Không dùng ID tăng dần (hotspot) ◻.
- Thời gian: `FieldValue.serverTimestamp()` khi ghi, `Timestamp` khi đọc; không tin đồng hồ máy.
- Lưu số tiền bằng số nguyên đơn vị nhỏ nhất, không `double`.

## 2. Converter – kiểu hoá ở biên (✔)
```dart
class Post {
  const Post({this.id, required this.authorId, required this.title, required this.createdAt});
  final String? id; final String authorId; final String title; final DateTime createdAt;

  factory Post.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snap, SnapshotOptions? _) {
    final data = snap.data()!;
    return Post(
      id: snap.id,
      authorId: data['authorId'] as String,
      title: (data['title'] as String?) ?? '',
      // serverTimestamp chưa về → null ở snapshot local: chịu null, đừng crash
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
  Map<String, Object?> toFirestore() =>
      {'authorId': authorId, 'title': title, 'createdAt': FieldValue.serverTimestamp()};
}
```
- Document cũ thiếu field mới → `as String?` + giá trị mặc định (dữ liệu production luôn có bản ghi cũ). Field sai kiểu → bắt, log non-fatal, bỏ qua doc đó thay vì làm hỏng cả danh sách.

## 3. Repository: query + phân trang (✔)
```dart
class PostPage { const PostPage(this.items, this.cursor); final List<Post> items; final DocumentSnapshot<Post>? cursor; }

abstract class PostRepository {
  Future<PostPage> firstPage({int limit = 20});
  Future<PostPage> nextPage(PostPage previous, {int limit = 20});
  Stream<List<Post>> watchMine(String uid);
  Future<String> create(Post post);
}

class FirestorePostRepository implements PostRepository {
  FirestorePostRepository(FirebaseFirestore db)            // inject, không dùng .instance
      : _posts = db.collection('posts').withConverter<Post>(
            fromFirestore: Post.fromFirestore, toFirestore: (p, _) => p.toFirestore());
  final CollectionReference<Post> _posts;
  Query<Post> get _ordered => _posts.orderBy('createdAt', descending: true);

  Future<PostPage> _run(Query<Post> q, int limit) async {
    final snap = await q.limit(limit).get();
    return PostPage(snap.docs.map((d) => d.data()).toList(),
        snap.docs.length < limit ? null : snap.docs.last);       // null = hết dữ liệu
  }
  @override Future<PostPage> firstPage({int limit = 20}) => _run(_ordered, limit);
  @override Future<PostPage> nextPage(PostPage p, {int limit = 20}) =>
      p.cursor == null ? Future.value(const PostPage([], null)) : _run(_ordered.startAfterDocument(p.cursor!), limit);
  @override Stream<List<Post>> watchMine(String uid) => _ordered.where('authorId', isEqualTo: uid)
      .snapshots().map((s) => s.docs.map((d) => d.data()).toList());
  @override Future<String> create(Post post) async => (await _posts.add(post)).id;
}
```
- Cursor phân trang bằng `startAfterDocument` (ổn định khi dữ liệu thay đổi). Không dùng "số trang".
- `watchMine` ở trên (`where authorId ==` + `orderBy createdAt`) **cần composite index** (authorId ASC, createdAt DESC) trên Firestore thật.

## 4. Index & giới hạn truy vấn
- Index đơn trường tự có. Cần **composite index** khi kết hợp `==` với `orderBy`/bất đẳng thức trên trường khác, hoặc nhiều `orderBy`. Thiếu → lỗi `failed-precondition: The query requires an index` kèm link tạo ✔ (doc queries: "Firestore suggests additional indexes through an error message").
- **Commit `firestore.indexes.json`** (lấy từ link lỗi hoặc `firebase firestore:indexes`) để các môi trường (dev/stage/prod) giống nhau. Index xây xong mới chạy được – có thể mất vài phút.
- Giới hạn ✔ (doc queries): `in` ≤ 30 giá trị; `array-contains-any` ≤ 30; `not-in` ≤ 10; OR (disjunction) ≤ 30 (Standard edition); mỗi nhánh OR chỉ 1 `array-contains`.
- Tìm kiếm chuỗi con/full-text **không có** ở Firestore → dùng dịch vụ tìm kiếm riêng, đừng giả bằng `>= x` `< x` cho mọi nhu cầu ◻.
- Đếm: `query.count().get()` (1 read mỗi tối đa 1.000 index entry ✔) thay vì tải cả danh sách.

## 5. Listener & vòng đời (tránh rò rỉ)
- Một listener = một kết nối + tính phí theo document đổi. **Mỗi `listen` phải có `cancel`**:
```dart
// ✅ để StreamBuilder/provider quản vòng đời
StreamBuilder<List<Post>>(stream: repo.watchMine(uid), builder: ...)
// ✅ tự listen thì giữ subscription và huỷ trong dispose/close
late final StreamSubscription<List<Post>> _sub = repo.watchMine(uid).listen(_onData, onError: _onError);
@override void dispose() { _sub.cancel(); super.dispose(); }
```
- ❌ Tạo stream trong `build()` (`stream: repo.watchMine(uid)` ở widget stateless rebuild liên tục) → mở listener mới mỗi lần rebuild: tạo stream một lần (initState / provider / bloc).
- ❌ Không có `onError`: lỗi `permission-denied` làm chết stream im lặng → luôn xử lý lỗi và hiển thị trạng thái.
- Đăng xuất → huỷ mọi listener trước khi `signOut` (nếu không sẽ nhận `permission-denied` hàng loạt).
- `snapshots(includeMetadataChanges: true)` chỉ khi cần biết `hasPendingWrites`/`isFromCache` (mặc định không phát event chỉ đổi metadata ✔).

## 6. Offline persistence
- **Android/Apple: bật mặc định; web: tắt mặc định** ✔ (doc enable-offline). Cấu hình trước khi dùng Firestore:
```dart
FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: 100 * 1024 * 1024);
```
- Dung lượng cache mặc định: doc Firebase nói 100 MB (Swift), dartdoc Flutter ghi 40 MB → **không dựa vào số mặc định, đặt tường minh** (tối thiểu 1 MB; `Settings.CACHE_SIZE_UNLIMITED` tắt dọn rác).
- Ghi khi offline được xếp hàng và đồng bộ khi có mạng, **last write wins** ✔ → ghi cần kiểm tra/đồng thời dùng transaction (online-only) hay phép `FieldValue.increment`.
- `Future` của `set/update` chỉ hoàn tất khi **server ack** – offline sẽ treo. UI đừng `await` ghi để chặn người dùng; cập nhật lạc quan qua listener (dữ liệu local hiện ngay).
- Doc không có trong cache khi offline: `get()` của document báo lỗi, collection trả rỗng ✔ (doc) → phân biệt "rỗng" và "chưa tải" bằng `snapshot.metadata.isFromCache`.
- Dữ liệu nhạy cảm/nhiều người dùng chung thiết bị: cache nằm trên đĩa, `clearPersistence()` chỉ gọi được khi instance chưa chạy (đầu phiên) và "không ghi đè an toàn" ✔ dartdoc → cân nhắc tắt persistence cho dữ liệu nhạy cảm (`flutter-security`, `flutter-offline-storage`).

## 7. Ghi: transaction, batch, tăng bộ đếm
- **Batch** (`db.batch()`): nhiều ghi nguyên tử, không đọc, ≤ 500 thao tác ◻; chạy được offline.
- **Transaction** (`runTransaction`): đọc rồi ghi dựa trên giá trị đọc; **chỉ online**, tự retry nên hàm bên trong phải không có side effect (không gọi API, không `setState`).
- Bộ đếm: `FieldValue.increment(1)`; bộ đếm nóng (>~1 ghi/giây/document ◻) cần shard.
- Xoá collection không có API một lệnh – xoá theo lô hoặc Cloud Function; không loop xoá từng doc ở client cho dữ liệu lớn.

## 8. Chi phí đọc (✔ doc pricing)
- Mỗi document trong kết quả = 1 read; **query rỗng tối thiểu 1 read**; listener tính 1 read cho mỗi doc thêm/đổi; xoá doc không tính read.
- Listener mất kết nối > 30 phút (persistence bật) hoặc kết nối lại khi persistence tắt = tính như query mới.
- `count()`: 1 read cho 0–1.000 index entry.
- Free: 50.000 read / 20.000 write / 20.000 delete mỗi ngày (reset nửa đêm giờ Thái Bình Dương). Doc không nói rõ đọc từ cache có tính tiền không → đọc từ cache (`Source.cache`) coi như miễn phí là ◻.
- Giảm đọc: `limit` mọi danh sách; không `snapshots()` toàn collection cho dữ liệu ít đổi (dùng `get()` + cache hoặc Remote Config); không để 2 màn cùng listen một query – chia sẻ qua repository/provider.

## 9. Security Rules (chỉ chỗ rules là hàng rào duy nhất)
- Mặc định **từ chối**; mở theo từng collection, kiểm `request.auth`, quyền sở hữu, **và hình dạng dữ liệu** (`request.resource.data`). Ví dụ đã chạy test thật (✔ Emulator, xem testing-and-emulator.md):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} { allow read, write: if request.auth != null && request.auth.uid == uid; }
    match /posts/{id} {
      allow read: if true;
      allow create: if request.auth != null && request.resource.data.authorId == request.auth.uid;
      allow update, delete: if request.auth != null && resource.data.authorId == request.auth.uid;
    }
  }
}
```
- Rules **không phải bộ lọc**: query phải khớp rules (nếu rule `read` yêu cầu `resource.data.authorId == uid` thì query phải `where('authorId', isEqualTo: uid)`), nếu không cả query bị từ chối 📖 (theo tài liệu Security Rules, chưa chạy thử riêng; nên thêm một ca test cho điều này trong bộ test rules).
- Rule hết hạn theo ngày/`if true` toàn cục = chặn release. Mọi thay đổi rules phải có test (testing-and-emulator.md) và được người review duyệt.
- Phân quyền theo vai trò: custom claims (đặt từ server) hoặc field trong document; không tin field do client tự ghi để cấp quyền.
- Lỗi `permission-denied` ở app: hiển thị đúng thông điệp (không "lỗi mạng"), đừng retry mù quáng.

## 10. Thêm: tránh lỗi quen thuộc
| Hiện tượng | Nguyên nhân thường gặp |
|---|---|
| UI hiện dữ liệu cũ sau đăng xuất rồi đăng nhập tài khoản khác | Cache persistence/listener chưa huỷ; repository singleton giữ state cũ |
| `Timestamp` null/crash ngay sau `add` | serverTimestamp chưa resolve ở snapshot local |
| Đọc tăng vọt sau bản phát hành | Listener trong `build()`, hoặc query thiếu `limit` |
| Test pass nhưng production `failed-precondition` | Emulator không kiểm index thật (📖) → kiểm trên project dev |
| Test pass nhưng production `permission-denied` | Test dữ liệu chưa chạy qua rules thật → test rules bằng Emulator |
