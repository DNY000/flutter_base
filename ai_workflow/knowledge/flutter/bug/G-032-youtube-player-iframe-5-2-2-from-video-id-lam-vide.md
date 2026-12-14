---
id: G-032
type: gotcha
area: flutter/bug
title: youtube_player_iframe 5.2.2: fromVideoId làm video có ID chứa dấu gạch ngang không phát, kẹt logo YouTube, không có lỗi
tags: [youtube, youtube_player_iframe, webview, playerId]
triggers: [fromVideoId, video YouTube kẹt logo, youtube_player_iframe không phát, không có sự kiện playerState, playerId]
files: []
jira: 
source: youtube_player_iframe-5.2.2: lib/src/controller/youtube_player_controller.dart:81,331; assets/player.html:123,126
verified: test
created: 2026-11-12
updated: 2026-11-12
confidence: high
status: active
---
## Hiện tượng
`YoutubePlayer` chỉ hiện nền đen + logo YouTube, không phát. `controller.listen` không phát ra sự kiện nào (kể cả `unStarted`),
không có `error`. Chỉ với video có ID chứa `-` (vd `1b1p_Y2c4-E`); ID chỉ gồm chữ/số (vd `dQw4w9WgXcQ`) vẫn phát bình thường.
Dễ nhầm với lỗi origin, regex lấy ID, video bị chặn nhúng, hay "chỉ link playlist lỗi".

## Nguyên nhân
Factory `YoutubePlayerController.fromVideoId` truyền `key: videoId` (controller.dart:81); `playerId = 'Youtube${key ?? hashCode}'`
(controller.dart:331) → `Youtube1b1p_Y2c4-E`. `playerId` được chèn làm định danh JS trần trong `assets/player.html`
(`<<playerId>>.postMessage(...)`, dòng 123/126) và làm tên JavaScriptChannel. `-` thành phép trừ → ReferenceError → sự kiện
player không về Dart. `_` KHÔNG gây lỗi (đã đo ID chỉ có `_`, vd `_OBlgSz8sSM`, `L_jWHffIx5E`, phát bình thường với factory gốc).
Trùng issue upstream https://github.com/sarbagyastha/youtube_player_flutter/issues/981 (mở từ 2024-08, vẫn "+1" 2025-12-10, chưa thấy bản sửa đã merge):
console `ReferenceError: YoutubeJl1 is not defined` cho ID `Jl1-bmN1b8o`; người dùng báo bản 5.1.3 không bị.

## Cách xử lý
Không dùng factory gốc. Tạo controller KHÔNG đặt `key` (playerId = hashCode) rồi nạp video bằng URL:

```dart
extension YoutubePlayerControllerEx on YoutubePlayerController {
  static YoutubePlayerController fromVideoId({required String videoId, YoutubePlayerParams params = const YoutubePlayerParams(),
      bool autoPlay = false, double? startSeconds, double? endSeconds}) {
    final c = YoutubePlayerController(params: params);
    final url = 'https://www.youtube.com/v/$videoId';
    autoPlay
        ? c.loadVideoByUrl(mediaContentUrl: url, startSeconds: startSeconds, endSeconds: endSeconds)
        : c.cueVideoByUrl(mediaContentUrl: url, startSeconds: startSeconds, endSeconds: endSeconds);
    return c;
  }
}
```
Đã đo trên iOS simulator (iPhone 13, webview_flutter 4.13.0): ID có `-` (`1b1p_Y2c4-E`, `Mm2v4Wqgl-M`) đi `unStarted → buffering → playing` sau khi dùng hàm trên.
Phương án tương đương: cùng controller không đặt `key` nhưng nạp bằng `loadVideoById`/`cueVideoById` thay vì URL `/v/` (đã đo cũng phát với ID có `-`
và ID có `_`). Docs IFrame API ghi `mediaContentUrl` của `loadVideoByUrl` đúng là dạng `http://www.youtube.com/v/VIDEO_ID?version=3`, không đánh dấu deprecated;
trong issue #981 có 1 người báo `cueVideoByUrl` không chạy với `Mm2v4Wqgl-M` nhưng không tái hiện được với `loadVideoByUrl` trên iOS 18.6 sim. Chưa thử Android.
Đã áp dụng ở dự án A và dự án B (đặt trong `lib/common/extensions/youtube_player_controller_ex.dart`).

## Cách tránh
Mọi chỗ tạo player iframe dùng hàm bọc ở trên, không gọi `YoutubePlayerController.fromVideoId`. Khi gỡ lỗi "video không phát", so sánh với video
đối chứng chỉ khác đúng một yếu tố (ID có/không có `-`); `--dart-define` kiểu bool chỉ nhận `true`/`false`. Kiểm tra lại nếu nâng package
lên bản mới hơn 5.2.2 (có thể đã sửa).
