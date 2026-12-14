#!/usr/bin/env bash
# Vòng tái hiện có người trong vòng lặp (human-in-the-loop).
# Copy file này sang .devtools/debug/, sửa các bước ở giữa, rồi chạy:
#   bash .devtools/debug/hitl-loop.sh
# NGƯỜI DÙNG chạy trong terminal của họ (agent không có bàn phím/stdin – chạy sẽ dừng ngay).
# Kết quả ghi vào hitl-result.env cạnh script để agent đọc.
#
#   step "<hướng dẫn>"          → hiện hướng dẫn, chờ Enter
#   capture BIEN "<câu hỏi>"    → hiện câu hỏi, đọc câu trả lời vào BIEN
#
# Cuối script in các giá trị dạng KEY=VALUE để agent đọc.
# `capture` in lại giá trị ra terminal (agent đọc được) → chỉ capture quan sát;
# đăng nhập/nhập mật khẩu để người dùng tự làm trong một `step`.

set -euo pipefail

if [ ! -t 0 ]; then
  echo "Script này cần người bấm/trả lời trong terminal – nhờ người dùng chạy: bash $0" >&2
  exit 2
fi
OUT="$(dirname "$0")/hitl-result.env"

step() {
  printf '\n>>> %s\n' "$1"
  read -r -p "    [Enter khi xong] " _
}

capture() {
  local var="$1" question="$2" answer
  printf '\n>>> %s\n' "$question"
  read -r -p "    > " answer
  printf -v "$var" '%s' "$answer"
}

# --- sửa từ đây ---------------------------------------------------------

step "Mở app (flavor dev) trên máy thật, đăng nhập bằng tài khoản test."

capture BI_LOI "Vào màn Danh sách đơn hàng, kéo để làm mới. Có lỗi/không hiện dữ liệu không? (y/n)"

capture THONG_BAO "Dán thông báo lỗi hoặc mô tả thấy gì (hoặc 'none'):"

# --- sửa tới đây --------------------------------------------------------

printf '\n--- Kết quả ---\n'
{
  printf 'BI_LOI=%s\n' "$BI_LOI"
  printf 'THONG_BAO=%s\n' "$THONG_BAO"
} | tee "$OUT"
printf '\nĐã ghi %s – quay lại Claude, báo đã xong.\n' "$OUT"
