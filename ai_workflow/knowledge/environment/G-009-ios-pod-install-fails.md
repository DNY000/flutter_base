---
id: G-009
type: gotcha
area: environment
title: iOS build/pod install lỗi sau khi nâng package (CocoaPods could not find compatible versions, deployment target)
tags: [ios, cocoapods, xcode, build, firebase]
triggers: [CocoaPods could not find compatible versions for pod, pod install, requires a higher minimum iOS deployment version, Error running pod install]
confidence: medium
status: active
---
## Hiện tượng
`fvm flutter build ios`/`run` báo lỗi pod sau khi đổi version plugin (thường Firebase).
## Cách xử lý (theo thứ tự, dừng khi hết lỗi)
1. Đọc pod nào đòi version/deployment target nào trong log.
2. Nâng `platform :ios, 'X'` trong `ios/Podfile` (và IPHONEOS_DEPLOYMENT_TARGET) đúng mức pod yêu cầu – kiểm tra chính sách hỗ trợ thiết bị trong README trước.
3. `cd ios && pod repo update && pod install --repo-update` (hoặc `pod update <PodName>`).
4. Vẫn lỗi: `fvm flutter clean && fvm flutter pub get`, xoá `ios/Pods` + `ios/Podfile.lock` (chỉ khi đã commit sạch, để còn so sánh), `pod install`.
## Đã thử nhưng sai
Xoá `Podfile.lock` đầu tiên → đổi version hàng loạt pod khác, khó review.
