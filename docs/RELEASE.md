# Thiết lập và phát hành Android, iOS

## Chạy thử

Chạy `flutter pub get` và `flutter run` trên thiết bị. Chỉ bản debug DEV thiếu `API_BASE_URL` dùng đăng nhập mẫu. Truyền `--dart-define=API_BASE_URL=...` để dùng backend DEV. Môi trường và URL được cố định khi build. Remote Config điều khiển bảo trì, phiên bản tối thiểu và các cờ tính năng.

## Đổi tên một lần

Dùng Node.js 20 trở lên từ thư mục gốc. Thay các giá trị ví dụ bằng thông tin đã đăng ký. Lệnh đầu chỉ liệt kê file sẽ thay đổi. Lưu các chỉnh sửa hiện tại trước khi dùng `--apply`.

```sh
node tool/rename.mjs "Tên App" ten_app vn.congty.tenapp vn.congty.tenapp
node tool/rename.mjs "Tên App" ten_app vn.congty.tenapp vn.congty.tenapp --apply
flutter pub get
```

Công cụ đổi tên package Dart, tên hiển thị và định danh mobile. Sau khi đổi ID, tạo lại cấu hình Firebase DEV bằng FlutterFire cho các định danh mới nếu chạy trực tiếp bằng `flutter run`. Kiểm tra lại deep link và các dịch vụ ngoài dự án.

## Cấu hình theo môi trường

Tạo `config/mobile/dev`, `config/mobile/staging`, `config/mobile/prod` theo nhu cầu. Mỗi thư mục chứa `google-services.json` từ ứng dụng Android và `config.json` theo mẫu dưới. Dùng dự án Firebase tương ứng cho từng môi trường. Các file này đã được bỏ qua trong Git.

```json
{
  "ENVIRONMENT": "prod",
  "API_BASE_URL": "",
  "FIREBASE_PROJECT_ID": "",
  "FIREBASE_SENDER_ID": "",
  "FIREBASE_BUCKET": "",
  "IOS_BUNDLE_ID": "",
  "IOS_FIREBASE_APP_ID": "",
  "IOS_FIREBASE_API_KEY": "",
  "APP_STORE_ID": ""
}
```

Điền URL HTTPS kèm tiền tố API, ví dụ đường dẫn kết thúc bằng `/v1`. Giá trị Firebase lấy từ `PROJECT_ID`, `GCM_SENDER_ID`, `STORAGE_BUCKET`, `BUNDLE_ID`, `GOOGLE_APP_ID`, `API_KEY` trong cấu hình iOS tương ứng. `APP_STORE_ID` là chuỗi chữ số trên App Store Connect. Các giá trị này được đóng gói vào ứng dụng. Không đưa khóa ký, mật khẩu hay thông tin tài khoản dịch vụ vào file.

```sh
node tool/mobile.mjs staging android --check
node tool/mobile.mjs prod android --check
node tool/mobile.mjs prod ios --check
node tool/mobile.mjs prod android
node tool/mobile.mjs prod ios
```

`--check` chỉ xác thực cấu hình cục bộ. DEV và STAGING tạo bản debug. PROD tạo AAB hoặc IPA. Android cần `android/key.properties` với `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. iOS cần macOS, Xcode, team và hồ sơ ký. Không chạy đồng thời hai build Android cùng chế độ vì chúng cùng dùng file Firebase tạm trong `android/app/src/<mode>`.

Workflow CD dùng GitHub Actions secrets `PROD_MOBILE_CONFIG` và `PROD_GOOGLE_SERVICES_JSON` chứa nội dung JSON nguyên bản. Với Android, thêm `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`. Tag dạng `v1.2.3` kích hoạt build. CI iOS dùng `--unsigned` để kiểm tra biên dịch và lưu Runner.app. Cần ký IPA trước khi tải lên App Store Connect.

## Hợp đồng API đang giả định

- `POST /auth/login` nhận email và password. `POST /auth/register` nhận thêm name.
- Phản hồi thành công có `user` với id dạng chuỗi, email, name và hai trường cùng cấp với user là `accessToken`, `refreshToken`. Các trường có thể nằm trong `data`.
- `POST /auth/forgot-password` nhận email. `DELETE /auth/account` và `POST /auth/logout` dùng phiên hiện tại. API trả HTTP lỗi hoặc `success: false` khi thất bại. Xóa tài khoản chỉ xóa dữ liệu phiên trên máy sau khi API thành công.

## Checklist trước khi phát hành

- [ ] Đối chiếu hợp đồng với backend thật. Kiểm tra đăng ký, đăng nhập, quên mật khẩu, làm mới phiên và xóa tài khoản thử nghiệm.
- [ ] Chạy `flutter analyze`, `flutter test --coverage`. Ngưỡng CI mặc định 25%, tùy chỉnh bằng biến GitHub `MIN_COVERAGE`.
- [ ] Kiểm tra Android và iOS thật khi online, offline, khi bật/tắt bảo trì và khi bắt buộc cập nhật. Xác nhận nút cập nhật mở đúng trang store.
- [ ] Đo nhiều lần khởi động nguội trên cùng thiết bị. Log `Bootstrap to first frame` đo từ lúc vào Dart đến callback cuối khung hình đầu, chưa bao gồm thời gian khởi tạo native hay thời điểm màn hình sẵn sàng tương tác.
- [ ] Kiểm tra deep link, thông báo, sinh trắc học, bản dịch, quyền truy cập và nội dung PrivacyInfo.xcprivacy trong bản đóng gói.
- [ ] Xác nhận application ID, số phiên bản, chữ ký, tệp symbols và kết quả kiểm tra trên kênh thử nghiệm của từng store.
