# drift migration & outbox – mẫu chi tiết

Nguồn: drift.simonbinder.eu (Migrations: getting started / step-by-step / testing), pub.dev `drift_dev`, `uuid`.
API drift đổi dần giữa các bản 2.x → đối chiếu docs của bản trong `pubspec.lock`; dự án đã có file migration/test → làm theo mẫu đó.

## drift – quy trình đổi schema ✔ (chạy thật: drift 2.35.4, drift_dev 2.35.3, sqlite3 3.9.1, Flutter 3.47.8 – v1 → v2 thêm cột → v3 thêm bảng; dùng Dart đi kèm Flutter SDK của dự án, không dùng bản dart cũ cài riêng trong PATH)
1. Sửa bảng (thêm cột nullable hoặc có `withDefault`, thêm bảng).
2. Tăng `schemaVersion` của database lên 1.
3. Lưu schema mới + sinh code bước migration và test (người dùng chạy nếu lệnh chưa được cấp quyền):
   ```bash
   dart run drift_dev make-migrations          # drift mới: cần khai báo databases trong build.yaml (mẫu ✔ bên dưới); sinh drift_schemas/, schema steps, test
   # drift cũ hơn: dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/
   ```
4. Viết bước migration:
```dart
@override
int get schemaVersion => 3;

@override
MigrationStrategy get migration => MigrationStrategy(
      onCreate: (m) => m.createAll(),
      onUpgrade: stepByStep(                         // hàm sinh trong file schema steps
        from1To2: (m, schema) async {
          await m.addColumn(schema.orders, schema.orders.note);
        },
        from2To3: (m, schema) async {
          await m.createTable(schema.outboxItems);
        },
      ),
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
```
   `build.yaml` ✔ (khai báo database cho make-migrations):
   ```yaml
   targets:
     $default:
       builders:
         drift_dev:
           options:
             databases:
               app_database: lib/data/db/app_database.dart
             schema_dir: drift_schemas/
             test_dir: test/drift/
   ```
5. Test migration (file test do make-migrations sinh – giữ, bổ sung kiểm dữ liệu). ⚠ `migrateAndValidate` CHỈ kiểm schema sau migrate, KHÔNG kiểm dữ liệu cũ còn nguyên → muốn chứng minh "giữ đơn hàng cũ" phải chèn dữ liệu bản cũ bằng `testWithDataIntegrity` ✔ (đổi kỳ vọng sai thì test đỏ):
```dart
// import theo đúng file test được sinh: drift_dev/api/migrations_native.dart, generated/schema.dart (GeneratedHelper), generated/schema_v1.dart as v1, schema_v2.dart as v2
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  group('migration', () {
    test('từ v1 lên v2 giữ nguyên đơn hàng cũ (cột mới null)', () async {
      final oldOrdersData = <v1.OrdersData>[const v1.OrdersData(id: 1, title: 'Đơn cũ')];
      final expectedNewOrdersData = <v2.OrdersData>[const v2.OrdersData(id: 1, title: 'Đơn cũ', note: null)];
      await verifier.testWithDataIntegrity(
        oldVersion: 1,
        newVersion: 2,
        createOld: v1.DatabaseAtV1.new,
        createNew: v2.DatabaseAtV2.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch.insertAll(oldDb.orders, oldOrdersData),
        validateItems: (newDb) async => expect(await newDb.select(newDb.orders).get(), expectedNewOrdersData),
      );
    });
  });
}
```
(File sinh sẵn đặt `expect(expectedNewOrdersData, actual)` ngược thứ tự – sửa thành `expect(actual, expected)` để thông báo lỗi đúng chiều.)
- Test **mọi** cặp version từ bản cũ nhất đang có người dùng tới bản mới.
- ❌ `onUpgrade: (m, from, to) => m.createAll()` – không tạo được bảng đã có, cột mới thiếu.
- ❌ Đổi tên cột bằng cách xoá + thêm → mất dữ liệu; dùng `m.renameColumn` / `alterTable` theo docs.

## DB theo user
```dart
LazyDatabase openUserDatabase(String userId) => LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(File(p.join(dir.path, 'app_$userId.sqlite')));
    });

Future<void> deleteUserDatabase(AppDatabase db, String userId) async {
  await db.close();
  final dir = await getApplicationDocumentsDirectory();
  final f = File(p.join(dir.path, 'app_$userId.sqlite'));
  if (await f.exists()) await f.delete();
}
```

## Outbox
```dart
class OutboxItems extends Table {
  TextColumn get id => text()();                       // UUID v4 tạo ở client – gửi làm idempotency key
  TextColumn get userId => text()();
  TextColumn get kind => text()();                     // 'createOrder', 'updateProfile' …
  TextColumn get payload => text()();                  // JSON
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('pending'))();   // pending | failed
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}
```
Bộ xử lý (một instance, chạy khi app resume / request thành công lại / người dùng kéo làm mới):
1. Lấy item `pending` của user hiện tại theo `createdAt`.
2. Gửi kèm header idempotency theo hợp đồng backend.
3. 2xx → xoá item, cập nhật cache. Lỗi mạng/5xx → `attempts++`, dừng vòng (backoff lần sau), giữ thứ tự.
   4xx nghiệp vụ → `status = failed`, báo người dùng (không retry mãi). 409 → nhánh xung đột theo chính sách đã chốt.
4. Không chạy song song hai vòng xử lý (cờ/lock).

## Test đồng bộ
- Máy chủ thử ghi lại request (`TestApiServer.requests`, `flutter-testing` → `references/rule-real-stack.md`; ✔ chạy thật: `close()` rồi gọi → ngoại lệ kết nối, `start()` lại cho cổng/`baseUrl` mới): offline (`server.close()` → client gặp lỗi kết nối THẬT) → ghi 2 thao tác → online (start máy chủ thử lại, cấp `baseUrl` mới) → đúng 2 request, đúng thứ tự, cùng idempotency key nếu retry.
- Gửi thất bại 5xx rồi thành công → server nhận cùng key 2 lần (server khử trùng), client xoá item một lần.
- Logout giữa chừng → outbox của user bị xoá, không gửi dưới token user khác.
