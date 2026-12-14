# Test code Firebase – Emulator Suite, Security Rules (quy tắc test dùng code THẬT)

Quy tắc chung: skill `flutter-testing` (`references/rule-real-stack.md`, nếu có). Test chạy repository/state/UI THẬT của app;
chỉ nguồn dữ liệu ở ranh giới I/O là thử. Với Firebase, ranh giới đó là **Firebase Emulator Suite** (Firestore/Auth/Functions/Storage thật về logic và rules).
KHÔNG dùng `fake_cloud_firestore`, `firebase_auth_mocks`, `mock_exceptions`, fake/mock `FirebaseRemoteConfig` hay fake tự viết thay repository.
Nguồn: firebase.google.com/docs/rules/unit-tests, /docs/emulator-suite/connect_firestore, /docs/app-check/flutter/default-providers; npm `@firebase/rules-unit-testing`, `firebase-tools`.
Bảng tầng test ở `flutter-testing` – ở đây chỉ nói riêng cho Firebase.

## 1. Chọn công cụ
1. **Emulator Suite** (project `demo-…`): test repository/state/UI/luồng nhiều màn với Firestore/Auth thật về hành vi; **bắt buộc** cho Security Rules.
2. Chưa có emulator → dùng project Firebase của môi trường dev với dữ liệu test riêng (uid/ID ngẫu nhiên mỗi test, dọn ở `tearDown`).
3. Không có cách tự động cho Remote Config thật và App Check thật → `manual_checks`. Remote Config trong test: để repository thật đọc giá trị mặc định
   (`setDefaults`) hoặc project dev; không thay `AppConfigSource` bằng lớp giả.
4. Test lỗi (permission-denied, not-found, mất mạng): tạo bằng dữ liệu/rules của emulator (rules từ chối, doc không tồn tại, tắt emulator) để code thật tự đi tới nhánh lỗi.

## 2. Unit/State với Emulator (◻ chưa chạy trong lần soạn này – cần `firebase emulators:start`)
```dart
group(FirestorePostRepository, () {
  late FirestorePostRepository repo;
  setUpAll(() async {
    await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: 'test', appId: '1:1:android:1', messagingSenderId: '1', projectId: 'demo-app'));
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
  });
  setUp(() async {
    await FirebaseAuth.instance.createUserWithEmailAndPassword(email: '${DateTime.now().microsecondsSinceEpoch}@example.test', password: 'secret1');
    repo = FirestorePostRepository(FirebaseFirestore.instance);    // repository THẬT
    // seed DỮ LIỆU mẫu vào emulator rồi để code thật đọc
  });
  // test(...) dùng `repo`
});
```
- `flutter test` (VM) không có native: `Firebase.initializeApp` có thể cần handler channel trả dữ liệu mẫu (`setMockMethodCallHandler` chỉ trả dữ liệu, xem `flutter-testing`) hoặc chạy test này ở `integration_test` trên máy ảo (§7). ◻ chưa kiểm chứng cách nào ổn định hơn.
- Chờ listener bằng `expectLater(stream, emitsInOrder(...))`/poll có timeout, không `Future.delayed` cố định.
- Emulator **không** báo thiếu composite index (hành vi emulator 📖) → index thật vẫn ghi `manual_checks`.

## 3. Test Widget/State
- Dựng UI + state + repository THẬT trỏ emulator (đúng đồ thị DI của app, chỉ khác cấu hình host emulator). Muốn màn hình loading/rỗng/lỗi/data → seed emulator hoặc rules để code thật tự tới trạng thái đó.
- Code chạm `*.instance` trước `initializeApp` → `[core/no-app] No Firebase App '[DEFAULT]' has been created` ✔ (tái hiện): khởi tạo trong `setUpAll` như §2.

## 6. Security Rules – bộ test riêng bằng Emulator (✔ đã chạy thật 4/4 xanh)
Rules là code nên cần test; dùng Emulator, không dùng bản giả. Cấu trúc đề xuất ở gốc repo (hoặc thư mục `firebase/`):
```
firebase.json            firestore.rules         firestore.indexes.json
test-rules/package.json  test-rules/rules.test.js
```
`firebase.json` (✔ dùng thật):
```json
{
  "firestore": { "rules": "firestore.rules", "indexes": "firestore.indexes.json" },
  "emulators": {
    "auth": { "port": 9099 },
    "firestore": { "port": 8080 },
    "ui": { "enabled": false },
    "singleProjectMode": true
  }
}
```
`rules.test.js` (✔ chạy thật bằng `node --test`, `@firebase/rules-unit-testing` 5.0.0 + `firebase` 12.x):
```js
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-app-rules',                       // tiền tố demo- : không chạm tài nguyên thật
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});
beforeEach(async () => { await env.clearFirestore(); });
after(async () => { await env.cleanup(); });

describe('users', () => {
  it('chủ sở hữu đọc/ghi được', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(setDoc(doc(db, 'users/alice'), { name: 'A' }));
  });
  it('người khác không đọc được', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => { await setDoc(doc(ctx.firestore(), 'users/bob'), { name: 'B' }); });
    await assertFails(getDoc(doc(env.authenticatedContext('alice').firestore(), 'users/bob')));
  });
  it('chưa đăng nhập bị từ chối', async () => {
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/alice')));
  });
});
describe('posts', () => {
  it('không mạo danh authorId', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(setDoc(doc(db, 'posts/p1'), { authorId: 'bob' }));
    await assertSucceeds(setDoc(doc(db, 'posts/p1'), { authorId: 'alice' }));
  });
});
```
Chạy (✔ kết quả thật: `tests 4, pass 4, fail 0`):
```bash
cd test-rules && npm install        # devDependencies: @firebase/rules-unit-testing, firebase, firebase-tools (cục bộ, không cài global)
npx firebase emulators:exec --only firestore --project demo-app-rules "npm test"
```
Điểm đã vấp khi kiểm chứng (✔ thật):
- **`firebase-tools` 15.x đòi JDK ≥ 21**: với JDK 17 báo "firebase-tools no longer supports Java version before 21". Đặt `JAVA_HOME` JDK 21 cho bước emulator (CI: setup-java 21).
- **`@firebase/rules-unit-testing` 6.0.0 (2026-10-07) đòi Node ≥ 24.12 và `firebase` ^13**; bản 5.0.0 chạy Node ≥ 20 với `firebase` ^12. Chọn cặp (rules-unit-testing, firebase) khớp Node của CI; 6.0.0 trên Node 22: 📖 không chạy thử (chỉ đọc `engines`).
- Dùng project id `demo-…` ✔ doc: emulator chỉ nói chuyện với emulator, không có nguy cơ chạm project thật.
- Dữ liệu persist giữa các test trong một lần chạy emulator ✔ doc → `clearFirestore()` trong `beforeEach`; `cleanup()` không xoá dữ liệu.
- Ca cần có cho mỗi collection: chưa đăng nhập, sai chủ sở hữu, đúng chủ sở hữu, **sai hình dạng dữ liệu** (thiếu field/field thừa/sai kiểu), query khớp và không khớp rules (📖 rules không phải bộ lọc).
- CI: job riêng "rules" chạy khi file `firestore.rules`/`firestore.indexes.json` hoặc `test-rules/` đổi; có thể gắn vào nightly (`dev e2e nightly`) nếu repo đã dùng.

## 7. Integration test Flutter với Emulator (📖 chưa chạy trên máy ảo trong lần soạn skill này)
Dùng khi cần luồng nhiều màn với hành vi Firestore/Auth thật (listener, rules, transaction) mà không có backend thật. Tầng **Integration** theo `flutter-testing` (Firebase Emulator).
```bash
npx firebase emulators:start --only auth,firestore --project demo-app     # terminal 1 (giữ chạy)
flutter test integration_test/posts_flow_test.dart -d <device>            # terminal 2
# hoặc một lệnh:  npx firebase emulators:exec --only auth,firestore --project demo-app "flutter test integration_test -d <device>"
```
```dart
// integration_test/support/emulator.dart
Future<void> initEmulators() async {
  await Firebase.initializeApp(options: const FirebaseOptions(
      apiKey: 'test', appId: '1:1:android:1', messagingSenderId: '1', projectId: 'demo-app'));
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);   // ✔ API có trong cloud_firestore 7.1.0
  await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);       // ✔ API có trong firebase_auth 7.0.1
}
```
- Phải gọi **trước** mọi truy cập dịch vụ ✔ dartdoc. Android emulator: `localhost`/`127.0.0.1` được **tự map sang `10.0.2.2`** (✔ mã nguồn, `automaticHostMapping`); iOS Simulator dùng `localhost`; **thiết bị thật**: dùng IP LAN của máy và chạy emulator với host `0.0.0.0` (trong `firebase.json` thêm `"host": "0.0.0.0"` cho từng emulator) 📖.
- Dùng App qua đúng đường inject (repository nhận `FirebaseFirestore.instance` đã trỏ emulator) – không rẽ nhánh `if (test)` trong code app.
- Dọn dữ liệu giữa các test: REST của emulator (📖) `DELETE http://localhost:8080/emulator/v1/projects/demo-app/databases/(default)/documents` và `DELETE http://localhost:9099/emulator/v1/projects/demo-app/accounts`; hoặc dùng uid/ID ngẫu nhiên mỗi test.
- Tạo người dùng test bằng `createUserWithEmailAndPassword` ngay trong test (emulator chấp nhận mọi email) – không cần tài khoản thật. Social login/OTP thật: ngoài emulator → Patrol/Maestro (`flutter-social-login`).
- Emulator **không** thay App Check/Remote Config: RC không có emulator tương đương cho Flutter 📖 → trong integration, repository thật đọc giá trị mặc định/project dev.
- Lệnh `flutter test integration_test` có thể chậm; chỉ giữ vài luồng chính (kim tự tháp `flutter-testing`).

## 8. Không test tự động được → `manual_checks`
| Việc | Vì sao | Cách kiểm 1 lần |
|---|---|---|
| Remote Config thật: điều kiện, % rollout, publish, throttle thật | Không có emulator RC cho Flutter; phụ thuộc console | Publish giá trị trên project dev, mở bản dev, xem `getValue(key).source == valueRemote` |
| App Check thật (Play Integrity/App Attest) | Cần máy thật + bản cài từ store/TestFlight | Bản release nội bộ → request Firestore → xem metrics "verified" trước khi bật enforcement |
| Composite index trên project thật | Emulator không phản ánh index đã build trên prod | Chạy query ở bản dev; deploy `firestore.indexes.json` rồi kiểm |
| Chi phí đọc thật, quota | Chỉ đo được trên project thật | Xem usage ở console sau khi chạy luồng chính |
| Đăng nhập social/OTP thật | OAuth/SMS thật | `flutter-social-login`, Patrol/Maestro |

## 9. Checklist test Firebase
- [ ] Repository nhận `FirebaseFirestore`/`FirebaseAuth` qua constructor/DI thật; test dùng chính repository đó trỏ emulator (không fake/mock lớp của app)
- [ ] Unit: converter (thiếu field/null), phân trang (trang cuối), listener phát lại, lỗi → lỗi app, mã `FirebaseAuthException` – bằng dữ liệu/rules của emulator
- [ ] Rules có bộ test Emulator (chưa đăng nhập / sai chủ / đúng chủ / sai dữ liệu); chạy được trong CI với JDK ≥ 21 và Node khớp (◻ CI chưa dựng)
- [ ] Integration (nếu có) dùng project `demo-…`, trỏ emulator trước khi dùng dịch vụ, không rẽ nhánh test trong code app
- [ ] RC/App Check/index thật ghi `manual_checks`

## 10. Bảng tầng test rút gọn
Tầng theo `flutter-testing` – "Phân tầng test".
| Cái cần kiểm | Tầng | Cách |
|---|---|---|
| Map model ↔ document, query, phân trang, listener, mã lỗi → lỗi app | **Unit** | repository thật + Firebase Emulator (seed dữ liệu mẫu) |
| Remote Config: logic force update/flag, default | **Unit + Widget** | code thật; giá trị mặc định (`setDefaults`) hoặc project dev |
| Màn hình theo từng trạng thái (loading/rỗng/lỗi/data) | **Widget** | UI + state + repository thật; nguồn dữ liệu (emulator) trả tình huống tương ứng |
| Luồng nhiều màn với hành vi Firestore/Auth | **Integration** | Firebase Emulator Suite, project `demo-…` |
| **Security Rules** | Bộ test riêng (Node) | `@firebase/rules-unit-testing` + `emulators:exec` |
| Smoke trên bản build thật, backend dev thật | **Maestro** | tài khoản test; RC/App Check thật xem §8 |
- **Không test tự động được**: giá trị Remote Config thật trên console (điều kiện, % rollout, throttle), App Check thật, chỉ mục Firestore thật → `manual_checks`, kiểm một lần khi bật.
