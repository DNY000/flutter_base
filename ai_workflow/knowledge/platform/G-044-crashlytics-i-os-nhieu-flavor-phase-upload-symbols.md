---
id: G-044
type: gotcha
area: platform
title: Crashlytics iOS nhiều flavor: phase Upload Symbols của flutterfire (--flutter-project firebase_app_id_file.json) đẩy dSYM mọi flavor lên MỘT app
tags: [crashlytics, dsym, ios, flavor, flutterfire]
triggers: [upload-symbols, firebase_app_id_file.json, unprocessed crashes, Upload dSYM, missing dSYM]
files: []
jira: 
created: 2026-11-19
updated: 2026-11-19
confidence: medium
status: active
---

## Triệu chứng
Crashlytics console của project/app flavor báo "N unprocessed crashes. Upload M dSYM files" hoặc "Missing dSYM", dù build phase upload vẫn báo thành công. Non-fatal/crash từ Dart không hiện.

## Vì sao
- `flutterfire configure` sinh phase "[firebase_crashlytics] Crashlytics Upload Symbols" = `upload-symbols --flutter-project "$PROJECT_DIR/firebase_app_id_file.json"`. File JSON chỉ chứa MỘT `GOOGLE_APP_ID` → dSYM mọi flavor (dev/staging/prod) lên cùng một app, thường là app chạy configure lần cuối (có khi một project demo).
- Dự án có nhiều flavor thường chép `ios/firebase/<flavor>/GoogleService-Info.plist` vào .app bằng một phase riêng, nên app runtime đúng nhưng dSYM sai.
- Config `Debug-*` mặc định `DEBUG_INFORMATION_FORMAT = dwarf` → không có dSYM → event từ bản debug không bao giờ được xử lý.

## Cách sửa (build thật chạy 2026-11-19, Xcode build simulator, FirebaseCrashlytics pod 10.x/11.x)
Thay shellScript của phase upload (project.pbxproj) bằng:
```sh
environment="default"
if [[ $CONFIGURATION =~ -([^-]*)$ ]]; then environment=${BASH_REMATCH[1]}; fi
"$PODS_ROOT/FirebaseCrashlytics/upload-symbols" --build-phase -gsp "${PROJECT_DIR}/firebase/${environment}/GoogleService-Info.plist"
```
(`--build-phase` tự lấy dSYM/platform từ biến môi trường Xcode; `/bin/sh` trên macOS hỗ trợ `[[ =~ ]]`.) Config debug cần thấy event: đặt `dwarf-with-dsym`. Log thành công: "Successfully uploaded Crashlytics build event and symbols" (không in app id → phải xác nhận trên console).

**Chưa xác nhận:** sau khi sửa, dSYM có vào ĐÚNG app trên Crashlytics console và hết cảnh báo "unprocessed crashes" hay chưa – mới thấy log build báo thành công. Đường dẫn plist ở trên theo quy ước của dự án gốc (`ios/firebase/<flavor>/`); dự án khác chỉnh theo nơi mình giữ `GoogleService-Info.plist`.

## Lưu ý
- Chạy lại `flutterfire configure` có thể ghi đè phase về `--flutter-project` → soát diff pbxproj.
- Upload thủ công: `ios/Pods/FirebaseCrashlytics/upload-symbols -gsp <plist> -p ios <thư mục .dSYM>`.
- Gặp ở dự án A (nhiều flavor iOS; `Runner.app.dSYM` của một archive dev thiếu trên console).

## Tìm dSYM ứng với UUID "Missing (required)" trên console
- Console Crashlytics → Dsyms liệt kê UUID thiếu. `mdfind "com_apple_xcode_dsym_uuids == <UUID>"` có thể không trả gì dù archive còn trên máy (gặp ở dự án A: không index) → dùng `for d in ~/Library/Developer/Xcode/Archives/*/*.xcarchive/dSYMs/*.dSYM; do dwarfdump --uuid "$d"; done | grep -i <UUID>`; dòng khớp cho biết archive + binary (Runner/App/Flutter/pod).
- Đọc `Info.plist` của archive (`ApplicationProperties:CFBundleIdentifier`, `CFBundleVersion`) để biết flavor + build; không có archive nào khớp = build từ máy khác/CI, cần lấy dSYM ở nơi đó.
- Bản sửa phase chỉ có tác dụng với archive **build sau** khi sửa; so mtime `project.pbxproj` với thời điểm archive trước khi kết luận build cũ dùng phase nào.
