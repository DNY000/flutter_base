---
id: G-041
type: gotcha
area: flutter/performance
title: audioplayers: lần phát đầu trễ 1-2s (player static lazy + AudioCache chép asset) – nạp sẵn lúc khởi động
tags: [audioplayers, audio, latency, preload, first-play]
triggers: [lần đầu phát âm thanh trễ, first play delay, audioplayers delay, AudioCache.loadAll]
files: [lib/common/ultis/helpers/play_audio_helpers.dart, lib/screens/app.dart]
jira: 
created: 2026-11-17
updated: 2026-11-17
confidence: medium
status: active
---
## Hiện tượng

Tiếng bấm ngắn (mp3 asset, phát bằng `AudioPlayer.play(AssetSource(...))`) lần đầu sau khi mở app trễ 1-2s mới nghe;
các lần sau phát liền. File mp3 đã cắt hết khoảng lặng đầu mà vẫn trễ → đây KHÔNG phải lỗi file âm thanh.

## Nguyên nhân

Đọc source audioplayers 6.5.1 (`audioplayer.dart`, `audio_cache.dart`): lần phát đầu phải làm cùng lúc
1. tạo player native: `AudioPlayer()` gọi `_create()` (global init + `platform.create`); nếu player là `static final` thì
   nó chỉ được tạo ở lần truy cập đầu tiên (static lazy của Dart);
2. `AudioCache.fetchToMemory`: `rootBundle.load` rồi ghi mp3 ra file tạm (`getTemporaryDirectory`) – chỉ lần đầu cho mỗi file
   (`loadedFiles` giữ lại), nên các lần sau nhanh;
3. prepare nguồn phát trên native.

## Cách xử lý

Nạp sẵn lúc khởi động, không await để không chặn khung hình đầu (mẫu: `PlayAudioHelpers.preload()`):
```dart
await AudioCache.instance.loadAll(paths);          // paths bỏ tiền tố 'assets/'
await _audioPlayer.setSource(AssetSource(paths.first)); // chạm static → tạo player + prepare sẵn
```
Gọi `unawaited(PlayAudioHelpers.preload())` trước `runApp` (lib/screens/app.dart, `wrapConstructor`). Bọc try/catch + log, vì
âm thanh không đáng làm app dừng. Test: mock channel `xyz.luan/audioplayers`; xem mẫu `test/audio_preload_test.dart` ở dự án A.

## Cách tránh

- Âm thanh phản hồi UI: luôn preload cùng lúc khởi động; đừng để player static tạo ở lần bấm đầu.
- Chưa xác nhận bằng đo trên máy thật (mới có test cơ chế). Nếu vẫn trễ: thử `PlayerMode.lowLatency` (Android SoundPool)
  hoặc player riêng cho từng âm. Đo ở profile/release, không đo ở debug.
- Bẫy kèm theo: hook format-dart định dạng lại cả file khi Edit → diff `app.dart` phình 223 dòng; sửa file lớn chưa format bằng script.
