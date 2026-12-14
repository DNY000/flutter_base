---
id: G-034
type: gotcha
area: flutter/testing
title: Maestro takeScreenshot: đường dẫn tuyệt đối bị từ chối ('resolves outside this run's takeScreenshot output folder')
tags: [maestro, takeScreenshot, e2e]
triggers: [resolves outside this run's takeScreenshot output folder, Invalid path for takeScreenshot, takeScreenshot]
files: []
jira: 
created: 2026-11-13
updated: 2026-11-13
confidence: high
status: active
---
## Hiện tượng

Flow có `- takeScreenshot: /đường/dẫn/tuyệt/đối/ảnh`. Các bước trước COMPLETED, riêng bước này FAILED:
`Invalid path ".../ảnh.png" for takeScreenshot: it resolves outside this run's takeScreenshot output folder.`
(Maestro 2.12.0, iOS). Cả flow tính là lỗi dù app đang ở đúng màn hình.

## Nguyên nhân

Maestro chỉ cho ghi ảnh vào thư mục output của lần chạy. Đường dẫn tuyệt đối nằm ngoài thư mục đó nên bị chặn.

## Cách xử lý

- Dùng tên tương đối: `- takeScreenshot: ten_anh` (Maestro tự thêm `.png`), và đặt thư mục bằng
  `maestro test --test-output-dir <thư mục> flow.yaml`; hoặc để mặc định `~/.maestro/tests/<thời điểm>/`.
- Cần ảnh ở chỗ cố định ngoài Maestro: chụp bằng `xcrun simctl io <udid> screenshot <file.png>` sau khi flow chạy xong.

## Cách tránh

Không đưa đường dẫn tuyệt đối/biến môi trường vào `takeScreenshot`. `dev e2e run` đã quản lý thư mục ảnh (`--out DIR`), flow chỉ cần tên ngắn.
