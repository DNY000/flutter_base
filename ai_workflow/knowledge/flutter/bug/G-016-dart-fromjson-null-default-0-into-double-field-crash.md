---
id: G-016
type: gotcha
area: flutter/bug
title: Dart fromJson: json['x'] ?? 0 gán vào field double crash khi JSON trả số nguyên (int is not a subtype of double)
tags: [dart, json, fromJson, double, typeerror]
triggers: [type 'int' is not a subtype of type 'double', ?? 0, fromJson double]
files: []
jira: 
created: 2026-10-29
updated: 2026-10-29
confidence: medium
status: active
---
## Hiện tượng
`TypeError: type 'int' is not a subtype of type 'double'` khi parse JSON; nếu fromJson chạy trong build (vd. convert list trong builder) → màn xám release, Crashlytics ghi fatal.

## Nguyên nhân
`late double h; ... h = json['height'] ?? 0` – literal `0` được suy luận thành 0.0 nên `null` thì OK,
nhưng jsonDecode trả `170`/`0` (không có phần thập phân) là **int** → gán vào double thất bại.
Đã chạy thử (Flutter 3.32.8): null→0.0 OK; 0, 170 → ERROR; 170.5 → OK. Lỗi chỉ lộ khi backend trả số nguyên → dễ lọt test.

## Cách xử lý
`h = (json['height'] as num?)?.toDouble() ?? 0;`

## Cách tránh
Mọi field double/num trong fromJson luôn qua `(x as num?)?.toDouble()`. Grep: `grep -rn "?? 0," lib/models` rồi đối chiếu kiểu field.
