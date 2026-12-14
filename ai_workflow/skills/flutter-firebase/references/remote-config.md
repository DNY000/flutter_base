# Remote Config – force update, feature flag, realtime, kiểm thử

Nguồn (2026-11-06): firebase.google.com/docs/remote-config/flutter/get-started, /loading, /parameters; mã nguồn `firebase_remote_config` 7.0.1 và
`firebase_remote_config_platform_interface` 3.0.9 (đọc trong pub cache). Ví dụ dưới đây ✔ đã `flutter analyze` + `flutter test` xanh (Flutter 3.47.8).

## 1. Sự thật về API (✔ đọc mã nguồn plugin)
| Điều | Chi tiết |
|---|---|
| Mặc định | `fetchTimeout` 60 s, **`minimumFetchInterval` 43200 s (12 giờ)** |
| `setDefaults` | Chỉ nhận `bool`/`num`/`String`; JSON → `jsonEncode` thành String (ném `ArgumentError` nếu sai kiểu) |
| Giá trị thiếu key | `getBool` → false, `getInt` → 0, `getDouble` → 0.0, `getString` → '' (nên luôn có default) |
| Nguồn giá trị | `getValue(key).source`: `valueStatic` / `valueDefault` / `valueRemote` – dùng để debug "vì sao đang dùng default" |
| `activate()` | trả true nếu có giá trị mới được kích hoạt, false nếu đã kích hoạt rồi |
| `ensureInitialized()` | đợi nạp cache cục bộ trước khi đọc – gọi sau `setDefaults` ở khởi động |
| Mã lỗi `fetch` (native) | `network-error`, `cancelled`, `throttled`, `forbidden` (API bị tắt), `remote-config-server-error`, `internal`/`unknown`; web: `fetch-client-network`, `fetch-timeout`, `fetch-throttle` |
| `lastFetchStatus` | `noFetchYet` / `success` / `failure` / `throttle`; `lastFetchTime` = epoch nếu chưa từng thành công |
| Realtime | `onConfigUpdated` → `RemoteConfigUpdate.updatedKeys`; **tự fetch**, bạn phải gọi `activate()`; desktop (Windows…) không nhận event; web: phải `fetchAndActivate` trước |
| `setCustomSignals` | Đưa thuộc tính tuỳ chỉnh để điều kiện targeting; có giới hạn kích thước, vượt thì bị bỏ |
Lệch nhỏ giữa nguồn: trang get-started của Firebase ghi realtime "không hỗ trợ Web", còn dartdoc plugin mô tả cách dùng trên web (phải `fetchAndActivate` trước) → ◻ nếu cần web, tự thử trước khi hứa.
Giới hạn console ✔ (docs/parameters): 3.000 parameter/project, key ≤ 256 ký tự, tổng 1.000.000 ký tự giá trị, kiểu String/Boolean/Number/JSON; 2.000 điều kiện.

## 2. Throttling & chọn chiến lược tải (✔ doc loading + nguồn plugin)
- Quá giới hạn fetch → `FirebaseException(code: 'throttled')` và `lastFetchStatus == throttle`. Số lượt cụ thể không còn công bố (giới hạn "5 lần/60 phút" thuộc SDK rất cũ – Android < 17.0.0, iOS < 6.3.0).
- Đọc giá trị đã cache (`getString`…) **không** gọi mạng, không tính throttle; chỉ `fetch*` mới tính.
- Debug: `minimumFetchInterval: Duration.zero`. Release: để mặc định 12 giờ, hoặc 1 giờ nếu có `onConfigUpdated`. **Đừng** giảm xuống vài phút ở release (doc cảnh báo cạn quota backend khi app phát hành rộng).
| Chiến lược | Dùng khi |
|---|---|
| **Kích hoạt giá trị cũ lúc khởi động, fetch nền, áp dụng ở lần mở sau** (loading: "next startup") | Mặc định cho flag/tham số – không chờ mạng, UI không nhảy |
| `fetchAndActivate` có timeout ngắn sau splash | Force update, thử nghiệm A/B (doc khuyên khi dùng A/B Testing) |
| `onConfigUpdated` + `activate()` | Kill-switch, banner, khẩn cấp – phản ứng trong lúc app mở |
Tránh `fetchAndActivate` ở nơi UI đổi hình rõ rệt giữa phiên (doc loading khuyên tránh).

## 3. Mẫu code – bọc sau interface (✔ biên dịch + test)
```dart
class AppConfig {
  const AppConfig({required this.minSupportedBuild, required this.recommendedBuild,
      required this.promoEnabled, required this.apiTimeoutSeconds});
  final int minSupportedBuild; final int recommendedBuild;
  final bool promoEnabled; final int apiTimeoutSeconds;
  static const defaults = AppConfig(minSupportedBuild: 0, recommendedBuild: 0,
      promoEnabled: false, apiTimeoutSeconds: 30);          // 0 = không ép cập nhật
}

enum UpdateRequirement { none, recommended, forced }
UpdateRequirement checkUpdate(AppConfig c, int currentBuild) {
  if (currentBuild < c.minSupportedBuild) return UpdateRequirement.forced;
  if (currentBuild < c.recommendedBuild) return UpdateRequirement.recommended;
  return UpdateRequirement.none;
}

abstract class AppConfigSource {            // UI/state chỉ biết interface này
  AppConfig get current;                    // đã activate, không gọi mạng
  Future<bool> refresh();                   // fetchAndActivate, không ném lỗi mạng
  Stream<AppConfig> get changes;            // realtime
}
```
```dart
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_remote_config/firebase_remote_config.dart';

class FirebaseAppConfigSource implements AppConfigSource {
  FirebaseAppConfigSource(this._rc, {this.debug = false});
  final FirebaseRemoteConfig _rc;
  final bool debug;

  static const _kMinBuild = 'min_supported_build';   // hằng số một chỗ; khớp tên trên console
  static const _kRecBuild = 'recommended_build';
  static const _kPromo = 'promo_enabled';
  static const _kTimeout = 'api_timeout_seconds';

  Future<void> init() async {                        // gọi sau Firebase.initializeApp
    await _rc.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: debug ? Duration.zero : const Duration(hours: 1),
    ));
    final d = AppConfig.defaults;
    await _rc.setDefaults({_kMinBuild: d.minSupportedBuild, _kRecBuild: d.recommendedBuild,
        _kPromo: d.promoEnabled, _kTimeout: d.apiTimeoutSeconds});
    await _rc.ensureInitialized();
  }

  @override
  AppConfig get current => AppConfig(minSupportedBuild: _rc.getInt(_kMinBuild),
      recommendedBuild: _rc.getInt(_kRecBuild), promoEnabled: _rc.getBool(_kPromo),
      apiTimeoutSeconds: _rc.getInt(_kTimeout));

  @override
  Future<bool> refresh() async {
    try { return await _rc.fetchAndActivate(); }
    on FirebaseException { return false; }           // throttled / network-error: dùng cache hoặc default
  }

  @override
  Stream<AppConfig> get changes => _rc.onConfigUpdated.asyncMap((_) async {
        await _rc.activate();
        return current;
      });
}
```
- Gắn vào khởi động: `await source.init(); unawaited(source.refresh());` (không chặn splash). Muốn chặn bằng force update → `await source.refresh().timeout(const Duration(seconds: 3), onTimeout: () => false)`.
- `onConfigUpdated` là stream nên **huỷ subscription** khi provider/bloc đóng; lỗi stream (`FirebaseException`) cũng nên bắt.
- Màn "bắt buộc cập nhật": `StreamBuilder<AppConfig>(stream: source.changes, initialData: source.current, …)` + `checkUpdate` → trả Scaffold chặn. Nút mở store dùng URL store (cấu hình cũng có thể để ở RC – `flutter-security`: validate URL, chỉ https/store scheme).

## 4. Thiết kế flag
- Tên key `snake_case`, có tiền tố theo loại (`feature_`, `kill_`, `min_`); một flag = một hành vi; ghi chú trên console mô tả tác dụng + ngày dự định gỡ. Flag cũ → xoá code **rồi** xoá key.
- Flag đổi hành vi phải có **mặc định an toàn** (tắt tính năng mới). Kill-switch có mặc định bật tính năng cũ.
- Kiểu JSON: lưu String JSON, parse chịu lỗi (`hostile-data` của flutter-testing); sai định dạng → quay về default, log non-fatal (`flutter-crash-analytics`).
- Điều kiện (version app, ngôn ngữ, % người dùng) cấu hình trên console; app không cần biết. Kiểm thử điều kiện = thủ công trên console (không tự động được).

## 5. Test (quy tắc test dùng code THẬT – `flutter-testing`; ví dụ cũ dùng fake `AppConfigSource` đã bỏ)
- Không fake/mock `AppConfigSource` hay `FirebaseRemoteConfig`. `checkUpdate`/`UpdateGate` chạy thật với `AppConfig` dựng từ DỮ LIỆU mẫu (giá trị cấu hình là dữ liệu đầu vào).
- Remote Config không có emulator cho Flutter: nguồn thật là `setDefaults` (đặt giá trị mặc định từng tình huống rồi để `FirebaseAppConfigSource` thật đọc) hoặc project Firebase dev. Phần cần plugin native → `integration_test` trên máy ảo (◻ chưa chạy). Ngoài ranh giới I/O thì handler channel chỉ để trả dữ liệu mẫu.
- Unit: `checkUpdate` ở các biên (min−1, min, rec, rec+1); default không ép; build number không so chuỗi ("9" > "10").
- Widget: `UpdateGate` hiển thị màn chặn khi `publish` nâng `minSupportedBuild` (✔ test chạy thật: pump → thấy Home → `publish` → `pump` → thấy màn chặn).
- Không tự động: giá trị/điều kiện thật trên console, throttle thật, độ trễ realtime thật → checklist thủ công 1 lần mỗi khi thêm flag quan trọng (publish giá trị trên môi trường dev, mở app bản dev, kiểm).
