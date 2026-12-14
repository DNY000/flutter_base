# Quyền riêng tư và tuân thủ store (MASVS-PRIVACY)

Lưu ý liên kết: skill `flutter-release`, `flutter-flavors`, `flutter-crash-analytics`, `flutter-push-deeplink`, `flutter-offline-storage`, `flutter-social-login`, `flutter-in-app-purchase`, `flutter-firebase`, `flutter-ci-gate`, `flutter-platform-channel` là module tuỳ chọn – chỉ theo liên kết khi dự án có skill đó.

Nguồn (tra 2026-11-06): mas.owasp.org/MASVS (PRIVACY-1..4; MASVS v2.1.0, phát hành 2024-01) ·
developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api (+ trang NSPrivacyAccessedAPIType, NSPrivacyTracking, NSPrivacyTrackingDomains, NSPrivacyCollectedDataTypes) ·
developer.apple.com/app-store/review/guidelines (5.1.1, 5.1.2) · support.google.com/googleplay/android-developer/answer/10787469 (Data safety) và /answer/13327111 (account deletion).
Ký hiệu: ✔ đã kiểm chứng với nguồn chính thức · 📖 theo tài liệu/kiến thức chung, chưa đối chiếu trang chính thức · ◻ kinh nghiệm/chưa kiểm chứng.
**Đây là hướng dẫn kỹ thuật, không phải tư vấn pháp lý.** Câu hỏi GDPR/PDPD/COPPA, chính sách bảo mật, độ tuổi → người phụ trách pháp lý/sản phẩm quyết định.
Quy trình phát hành, upload store → skill **flutter-release** (mục privacy manifest); ở đây là phần hiểu và khai báo đúng.

## 1. MASVS-PRIVACY – bốn control và việc cụ thể trong app Flutter
| Control (✔ tên theo MASVS v2.1.0) | Việc làm |
|---|---|
| PRIVACY-1 "The app minimizes access to sensitive data and resources" | Xin quyền tối thiểu/đúng lúc (flutter-permissions); photo picker thay quyền thư viện; vị trí gần đúng; không thu thập "phòng khi cần" |
| PRIVACY-2 "The app prevents identification of the user" | Analytics/Crashlytics dùng id nội bộ (không email/SĐT); không gom "fingerprint" (ID thiết bị, IP, hành vi) cho mục đích khác mục đích khai báo; không tái dùng id chống gian lận cho đo lường quảng cáo |
| PRIVACY-3 "The app is transparent about data collection and usage" | Privacy policy trong app + store; khai báo store khớp thực tế (§2–§4); usage description cụ thể |
| PRIVACY-4 "The app offers user control over their data" | Xoá tài khoản trong app (§5); tắt analytics/quảng cáo; xuất/xoá dữ liệu theo luật áp dụng |
Mỗi lần **thêm SDK** (analytics, ads, attribution, crash, chat, map…): ghi lại SDK thu thập gì → cập nhật cả 3 nơi: Privacy manifest (iOS), App Privacy (App Store Connect), Data safety (Play) + privacy policy.

## 2. iOS Privacy Manifest – `PrivacyInfo.xcprivacy`
✔ Apple (Describing use of required reason API): API "required reason" dễ bị lạm dụng để fingerprint; **từ 2024-05-01 app không khai báo lý do dùng các API này trong privacy manifest sẽ không được App Store Connect chấp nhận**; trước đó Apple gửi email nhắc khi upload.
Phải khai báo cho code **của app** (trong manifest của app) và code **của SDK** (trong manifest của SDK – app không khai hộ SDK được).
Khoá gốc ✔: `NSPrivacyTracking` (Boolean – có dùng dữ liệu để "tracking" theo App Tracking Transparency không), `NSPrivacyTrackingDomains` (khi không có quyền ATT, request tới các domain này **bị lỗi** ✔),
`NSPrivacyCollectedDataTypes` (mảng: loại dữ liệu, có liên kết danh tính không, có dùng để tracking không, mục đích), `NSPrivacyAccessedAPITypes` (mảng: category + lý do).
5 category ✔ (API và mã lý do trích từ trang Apple):
| `NSPrivacyAccessedAPIType` | API tiêu biểu | Mã lý do thường gặp |
|---|---|---|
| `NSPrivacyAccessedAPICategoryUserDefaults` | `UserDefaults` | `CA92.1` đọc/ghi dữ liệu chỉ của chính app; `1C8F.1` cùng App Group |
| `NSPrivacyAccessedAPICategoryFileTimestamp` | `stat`, `fstat`, `getattrlist`… | `C617.1` file trong container của app; `DDA9.1` hiển thị cho người dùng; `3B52.1` file người dùng chọn |
| `NSPrivacyAccessedAPICategorySystemBootTime` | `mach_absolute_time()` | `35F9.1` đo khoảng thời gian trong app; `8FFB.1` tính timestamp tuyệt đối |
| `NSPrivacyAccessedAPICategoryDiskSpace` | `statfs`, `statvfs`… | `E174.1` kiểm tra đủ chỗ ghi file; `85F4.1` hiển thị cho người dùng |
| `NSPrivacyAccessedAPICategoryActiveKeyboards` | danh sách bàn phím active | `54BD.1` tuỳ biến UI; `3EC4.1` chỉ cho app bàn phím |
Chỉ khai báo **lý do đúng thực tế sử dụng**; Apple ghi dữ liệu thu được chỉ dùng cho lý do đã khai (nhiều lý do cấm gửi dữ liệu ra khỏi thiết bị). Danh sách có thể đổi → đọc trang Apple khi làm.
```xml
<!-- ios/Runner/PrivacyInfo.xcprivacy – thêm vào target Runner trong Xcode (Copy Bundle Resources). Ví dụ app chỉ dùng UserDefaults cho dữ liệu riêng, không tracking -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>NSPrivacyTracking</key><false/>
  <key>NSPrivacyTrackingDomains</key><array/>
  <key>NSPrivacyCollectedDataTypes</key><array/>
  <key>NSPrivacyAccessedAPITypes</key>
  <array><dict>
    <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
    <key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array>
  </dict></array>
</dict></plist>
```
Trong Flutter:
- 📖 Engine Flutter và nhiều plugin chính thức tự mang manifest của họ (engine: có manifest riêng; trong repo flutter/packages chỉ `shared_preferences` cần khai báo vì dùng UserDefaults – theo commit/PR công khai). Manifest của app **không thay thế** manifest của SDK.
- Plugin của bên thứ ba / bản cũ có thể **chưa** có manifest → upload bị cảnh báo. Xử lý: nâng plugin lên bản có manifest (skill flutter-upgrade); không có → mở issue/PR cho plugin, hoặc khai ở manifest app theo hướng dẫn Apple cho trường hợp cụ thể ◻ (hỏi người dùng).
- Kiểm có file manifest trong plugin sau khi cài pod:
```bash
find ios/Pods -name PrivacyInfo.xcprivacy 2>/dev/null | sort          # plugin nào có manifest
ls ios/Runner/PrivacyInfo.xcprivacy                                    # của app
```
- 📖 Xcode: Product > Archive > Organizer > "Generate Privacy Report" gộp manifest của app + SDK để đối chiếu với khai báo App Privacy (kiểm tay, người dùng chạy).
- `scripts/security_grep.sh` ghi LOW (IOS-06) nếu không thấy `ios/Runner/PrivacyInfo.xcprivacy` – nhắc kiểm, **không** nghĩa là chắc chắn bị từ chối (app không gọi API trực tiếp vẫn có thể không cần file này ◻).

## 3. Apple: App Privacy ("nutrition label") và ATT
- App Privacy trong App Store Connect là phần khai báo **riêng** của chủ app (loại dữ liệu thu thập, có liên kết danh tính, có tracking) 📖; phải khớp hành vi thực + SDK. Privacy manifest hỗ trợ đối chiếu nhưng không tự điền hộ.
- ✔ Guideline 5.1.1(i): mọi app phải có link privacy policy trong App Store Connect **và** trong app, dễ truy cập.
- ✔ Guideline 5.1.2(i): không dùng/chia sẻ dữ liệu cá nhân khi chưa có quyền; **tracking cần quyền rõ ràng qua App Tracking Transparency**. Cần `NSUserTrackingUsageDescription` trong Info.plist 📖 và plugin gọi ATT (thêm dependency = hỏi người dùng).
- Không tracking → không cần ATT; đặt `NSPrivacyTracking` = false, và **đừng** thêm SDK quảng cáo/attribution "cho chắc".

## 4. Google Play: Data safety form ✔ (support.google.com/…/10787469)
- **Mọi app** trên Play phải điền (track closed/open/production; chỉ internal testing và vài loại app đặc biệt được miễn); app không thu thập gì vẫn phải điền và có link privacy policy.
- Phải khai: **dữ liệu thu thập** (gồm dữ liệu do thư viện/SDK gửi đi khỏi thiết bị), **chia sẻ với bên thứ ba** (có ngoại lệ: nhà cung cấp dịch vụ, yêu cầu pháp lý, dữ liệu ẩn danh hoàn toàn), **mã hoá khi truyền** (TLS/HTTPS), **cơ chế yêu cầu xoá dữ liệu**.
- Dữ liệu qua SDK **phải** có trong form; xem hướng dẫn Data safety của từng nhà cung cấp SDK và Google Play SDK Index.
- Việc kỹ thuật liên quan: (a) "encrypted in transit" chỉ đúng khi *mọi* kênh dùng TLS → MASVS-NETWORK; (b) "deletion" đúng khi có luồng xoá thật (§5); (c) thêm SDK mới → mở lại form.
- Cập nhật form **trước** khi phát hành bản có SDK/dữ liệu mới (flutter-release có checklist store).

## 5. Xoá tài khoản (PRIVACY-4)
✔ Apple 5.1.1(v): app cho **tạo tài khoản** thì phải cho **xoá tài khoản ngay trong app**. ✔ Google Play (User Data policy): app cho tạo tài khoản phải có (1) đường xoá **trong app** và (2) **trang web** để yêu cầu xoá không cần cài lại app (link khai ở Data safety); được giữ một số dữ liệu cho bảo mật/chống gian lận/pháp lý nếu công bố rõ trong privacy policy; đã áp dụng cưỡng chế sau 2024-05-31.
Thiết kế luồng (checklist cho người làm + review):
- [ ] Mục "Xoá tài khoản" dễ thấy (Cài đặt > Tài khoản), không giấu sau liên hệ hỗ trợ.
- [ ] Giải thích hậu quả + thời gian xử lý; xác nhận hai bước; **xác thực lại ở server** (AUTH-3) trước khi xoá.
- [ ] Gọi API xoá thật ở backend (xoá/ẩn danh dữ liệu, thu hồi token, huỷ đăng ký push, huỷ subscription nếu có → skill flutter-in-app-purchase: subscription mua qua store phải hướng dẫn huỷ ở store ◻).
- [ ] Sau khi server xác nhận: xoá dữ liệu cục bộ (secure storage, DB, cache, cookie WebView), đăng xuất khỏi Firebase/Google/Apple sign-in, về màn đầu. Đăng nhập Apple: thu hồi token Sign in with Apple khi xoá tài khoản 📖 (flutter-social-login).
- [ ] Trang web xoá (Play) hoạt động, nêu tên app/nhà phát triển.
- [ ] Test: unit test repository (gọi đúng API rồi mới xoá local; lỗi mạng → **không** xoá local và báo người dùng); widget test màn xác nhận; E2E bản stage ở Maestro/Patrol nếu đã có (tầng chọn theo flutter-testing).

## 6. Consent và analytics (PRIVACY-2/3)
- Nguyên tắc ◻: thu thập analytics/quảng cáo **sau** khi có consent nếu luật vùng người dùng yêu cầu (EU/EEA, v.v.) – mặc định an toàn: **tắt thu thập cho tới khi người dùng đồng ý**, cho phép đổi ý trong Cài đặt.
- Firebase 📖: tắt thu thập mặc định bằng cờ native (Android meta-data `firebase_analytics_collection_enabled`=false; iOS Info.plist `FIREBASE_ANALYTICS_COLLECTION_ENABLED`=false) rồi bật bằng `FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true)` sau consent; Crashlytics tương tự (`setCrashlyticsCollectionEnabled`). Tên khoá chính xác: đối chiếu firebase.google.com khi làm.
  Chi tiết event/PII/consent mode → skill **flutter-crash-analytics**; cấu hình Firebase → **flutter-firebase**.
- Không gửi PII vào tham số event, user property, tên màn hình (vd. `/profile/nguyen.van.a@mail.com`); id nội bộ không suy ra được người.
- Không đọc ID quảng cáo (IDFA/AAID) nếu không dùng quảng cáo/attribution; Android 13+ có quyền `AD_ID` do SDK kéo vào manifest 📖 → xem manifest merged và gỡ nếu không dùng (và khai đúng ở Data safety).
- Dữ liệu trẻ em (độ tuổi) có luật riêng → ngoài phạm vi kit, báo người phụ trách pháp lý ◻.

## 7. Thông báo, clipboard, ảnh chụp màn hình (PRIVACY-1, STORAGE-2)
- Nội dung push không chứa dữ liệu nhạy cảm (OTP, số dư, nội dung tin nhắn riêng) nếu màn khoá có thể hiện preview; gửi "Bạn có tin nhắn mới" rồi tải nội dung sau khi mở app (flutter-push-deeplink).
- Ảnh/video người dùng chọn: dùng picker hệ thống; không tải cả thư viện; xoá file tạm sau dùng; bỏ EXIF vị trí khi upload nếu không cần ◻.

## 8. Checklist review diff có dữ liệu người dùng / SDK
- [ ] Thêm dependency mới → đã đọc SDK thu thập gì; cập nhật Data safety + App Privacy + manifest + policy (hoặc ghi rõ "chưa – chờ người phụ trách").
- [ ] Dữ liệu mới thu thập có mục đích, thời hạn lưu, đường xoá; không PII trong log/event.
- [ ] Quyền mới: lý do + usage description cụ thể + xin đúng lúc.
- [ ] Có tài khoản → có xoá tài khoản trong app + link web (Play).
- [ ] Consent: mặc định không thu thập trước khi đồng ý (nếu luật yêu cầu); đổi ý được.
