#!/usr/bin/env python3
"""Patrol cho Android: sửa android/app/build.gradle(.kts) – thay cho các bước sửa tay trong references/tool-patrol.md §3b.

    python3 patch_gradle.py [đường/dẫn/android] [--dry-run]

Làm gì (idempotent – chạy lại thì báo "đã có" và thoát 0; mỗi phần được kiểm riêng):
  1. defaultConfig: testInstrumentationRunner = PatrolJUnitRunner + testInstrumentationRunnerArguments["clearPackageData"] = "true"
  2. testOptions { execution = "ANDROIDX_TEST_ORCHESTRATOR" } (thêm vào khối testOptions có sẵn, hoặc tạo khối mới sau defaultConfig)
  3. dependencies { androidTestUtil("androidx.test:orchestrator:1.5.1") } (thêm vào khối dependencies cấp file, hoặc tạo mới ở cuối file)
Hỗ trợ Kotlin DSL (build.gradle.kts – ✔ chạy thật Flutter 3.47.8, Patrol 4.11.0) và Groovy (build.gradle – ◻ mới kiểm bằng test chuỗi).
KHÔNG làm: tạo MainActivityTest.java (do `dev test init --patrol` làm), thêm khối `patrol:` vào pubspec.yaml, cài package patrol.
Chỉ dùng thư viện chuẩn (Python 3.9+). Luôn xem `git diff android/` trước khi commit. `--dry-run`: chỉ in sẽ sửa gì, không ghi file.
"""
import re
import sys
from pathlib import Path

RUNNER = "pl.leancode.patrol.PatrolJUnitRunner"
ORCHESTRATOR = "androidx.test:orchestrator:1.5.1"
EXECUTION = "ANDROIDX_TEST_ORCHESTRATOR"


class PatchError(Exception):
    pass


def find_gradle(android_dir):
    """→ (đường dẫn file, is_kotlin)."""
    app = Path(android_dir) / "app"
    for name, kotlin in (("build.gradle.kts", True), ("build.gradle", False)):
        if (app / name).is_file():
            return app / name, kotlin
    raise PatchError(f"không thấy {app}/build.gradle(.kts) – truyền đường dẫn thư mục android của dự án")


def matching_brace(text, open_idx):
    """Vị trí `}` khớp với `{` ở open_idx; bỏ qua chuỗi và comment. → -1 nếu không khớp."""
    depth, i, n = 0, open_idx, len(text)
    while i < n:
        ch = text[i]
        if text.startswith("//", i):
            nl = text.find("\n", i)
            i = n if nl < 0 else nl
            continue
        if text.startswith("/*", i):
            end = text.find("*/", i + 2)
            i = n if end < 0 else end + 2
            continue
        if ch in "\"'":
            j = i + 1
            while j < n and text[j] != ch:
                j += 2 if text[j] == "\\" else 1
            i = j + 1
            continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def find_block(text, header, top_level=False):
    """Khối `header {…}` đầu tiên → (vị trí `{`, vị trí `}`, thụt lề của dòng header) hoặc None.
    top_level=True: chỉ nhận header ở đầu dòng (không thụt lề)."""
    pattern = (r"(?m)^()" if top_level else r"(?m)^([ \t]*)") + re.escape(header) + r"\s*\{"
    m = re.search(pattern, text)
    if not m:
        return None
    open_idx = m.end() - 1
    close_idx = matching_brace(text, open_idx)
    if close_idx < 0:
        raise PatchError(f"khối `{header} {{` không đóng ngoặc – file lỗi cú pháp?")
    return open_idx, close_idx, m.group(1)


def insert_in_block(text, close_idx, indent, lines):
    """Chèn `lines` ngay trước `}` đóng khối (mỗi dòng thụt lề indent + 4 khoảng trắng)."""
    pad = indent + "    "
    line_start = text.rfind("\n", 0, close_idx) + 1
    before = text[:line_start]
    if text[line_start:close_idx].strip():          # `}` nằm cùng dòng với nội dung: xuống dòng trước
        before = text[:close_idx].rstrip(" \t") + "\n"
        line_start = len(before)
        rest = text[close_idx:]
    else:
        rest = text[line_start:]
    return before + "".join(f"{pad}{ln}\n" for ln in lines) + rest


def patch(text, kotlin):
    """→ (văn bản mới, danh sách thay đổi đã làm). Ném PatchError nếu không nhận ra cấu trúc file."""
    changes = []
    if RUNNER not in text:
        blk = find_block(text, "defaultConfig")
        if not blk:
            raise PatchError("không thấy khối defaultConfig { … } trong build.gradle(.kts)")
        _, close_idx, indent = blk
        lines = ([f'testInstrumentationRunner = "{RUNNER}"', 'testInstrumentationRunnerArguments["clearPackageData"] = "true"']
                 if kotlin else [f'testInstrumentationRunner "{RUNNER}"', 'testInstrumentationRunnerArguments clearPackageData: "true"'])
        text = insert_in_block(text, close_idx, indent, lines)
        changes.append("defaultConfig: testInstrumentationRunner + clearPackageData")
    if EXECUTION not in text:
        exec_line = f'execution = "{EXECUTION}"' if kotlin else f'execution "{EXECUTION}"'
        blk = find_block(text, "testOptions")
        if blk:
            _, close_idx, indent = blk
            text = insert_in_block(text, close_idx, indent, [exec_line])
        else:
            dc = find_block(text, "defaultConfig")
            if not dc:
                raise PatchError("không thấy khối defaultConfig { … } để đặt testOptions sau nó")
            _, close_idx, indent = dc
            at = close_idx + 1
            text = text[:at] + f"\n\n{indent}testOptions {{\n{indent}    {exec_line}\n{indent}}}" + text[at:]
        changes.append(f"testOptions: execution = {EXECUTION}")
    if ORCHESTRATOR not in text:
        dep = f'androidTestUtil("{ORCHESTRATOR}")' if kotlin else f'androidTestUtil "{ORCHESTRATOR}"'
        blk = find_block(text, "dependencies", top_level=True)
        if blk:
            _, close_idx, indent = blk
            text = insert_in_block(text, close_idx, "", [dep])
        else:
            text = text.rstrip("\n") + f"\n\ndependencies {{\n    {dep}\n}}\n"
        changes.append("dependencies: androidTestUtil(orchestrator)")
    return text, changes


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    dry = "--dry-run" in argv
    unknown = [a for a in argv if a.startswith("--") and a != "--dry-run"]
    if unknown or len(args) > 1:
        print(__doc__)
        return 2
    try:
        path, kotlin = find_gradle(args[0] if args else "android")
        old = path.read_text(encoding="utf-8")
        new, changes = patch(old, kotlin)
    except PatchError as e:
        print(f"LỖI: {e}", file=sys.stderr)
        return 1
    if not changes:
        print(f"đã có đủ cấu hình Patrol trong {path} – không sửa gì")
        return 0
    for c in changes:
        print(f"{'(dry-run) sẽ thêm' if dry else 'đã thêm'}: {c}")
    if not dry:
        path.write_text(new, encoding="utf-8")
        print(f"đã ghi {path} – xem `git diff` trước khi commit")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
