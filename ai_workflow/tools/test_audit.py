#!/usr/bin/env python3
"""
dev test audit: KIỂM KÊ toàn bộ test hiện có vi phạm quy tắc "test chạy code THẬT, chỉ giả dữ liệu" (docs/plans/test-real-stack.md).

  dev test audit [--json] [--root DIR] [--top N]

TS009 của `dev test lint` chỉ xét DÒNG MỚI THÊM nên dự án cũ có sẵn Mock/Fake không bị báo; lệnh này quét TẤT CẢ `test/**.dart` và
`integration_test/**.dart` (monorepo: từng package) bằng CÙNG bộ mẫu nhận diện của TS009 (import từ test_lint), rồi báo: tổng file / file vi phạm /
tỷ lệ, số lượng theo loại, xếp hạng file (top N, mặc định 15) kèm số dòng đầu mỗi loại và thứ tự chuyển gợi ý.
Đây là BÁO CÁO, không phải cổng: luôn thoát 0, không sửa file nào. Bỏ qua có lý do (`// real-stack: ignore <lý do ≥ 8 ký tự>`) không tính là vi phạm
(đếm riêng ở "đã cho phép"). `--json` để máy đọc / lưu làm mốc (ratchet: số vi phạm không tăng).
Chỉ thư viện chuẩn.
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path

CURRENT_DIR = Path(__file__).resolve().parent
if str(CURRENT_DIR) not in sys.path:
    sys.path.insert(0, str(CURRENT_DIR))

import test_lint  # noqa: E402

CATEGORIES = (
    ("mock_lib", "Mock lớp lib (class Mock…/extends Mock)"),
    ("fake_lib", "Fake lớp lib (class Fake…/extends Fake/implements lớp lib)"),
    ("mock_cubit_bloc", "MockCubit/MockBloc/MockNotifier"),
    ("when_listen", "whenListen"),
    ("stub_when", "stub when(() => …)"),
    ("fallback_value", "registerFallbackValue"),
    ("override_with", "overrideWith provider của app"),
    ("fixed_delay", "Future.delayed/sleep cố định"),
)
LABELS = dict(CATEGORIES)
MOCK_CLASS_RE = re.compile(r"\bclass\s+\w+[^{;]*?\b(?:extends\s+Mock\b|with\s+Mock\w*)|\bclass\s+Mock[A-Z]\w*")
FAKE_CLASS_RE = re.compile(r"\bclass\s+Fake[A-Z]\w*|\bextends\s+Fake\b")
CUBIT_RE = re.compile(r"\b(?:MockCubit|MockBloc|MockNotifier)\b")
WHEN_LISTEN_RE = re.compile(r"(?<![\w.])whenListen\s*\(")
STUB_RE = test_lint.TS009_NAME_RES[5]
FALLBACK_RE = test_lint.TS009_NAME_RES[6]


def classify(code, symbols):
    """Tập loại vi phạm của MỘT dòng code (đã che chuỗi/comment); rỗng = sạch."""
    cats = set()
    if test_lint.clock_boundary_class(code):      # lớp giờ cố định ở ranh giới: được phép từ 2026-11-13
        return cats
    if WHEN_LISTEN_RE.search(code):
        cats.add("when_listen")
    if CUBIT_RE.search(code):
        cats.add("mock_cubit_bloc")
    if STUB_RE.search(code):
        cats.add("stub_when")
    if FALLBACK_RE.search(code):
        cats.add("fallback_value")
    if MOCK_CLASS_RE.search(code) and "mock_cubit_bloc" not in cats:
        cats.add("mock_lib")
    elif FAKE_CLASS_RE.search(code):
        cats.add("fake_lib")
    if not cats & {"mock_lib", "fake_lib", "mock_cubit_bloc"}:
        m = test_lint.IMPLEMENTS_RE.search(code)
        classes = symbols[0] if symbols else set()
        if m and classes and any(n in classes for n in re.findall(r"(?<![\w.])([A-Z]\w*)\b(?!\.)", m.group(1))):
            cats.add("fake_lib")
    for m in test_lint.OVERRIDE_RE.finditer(code):
        provs = symbols[1] if symbols else set()
        if not symbols or m.group(1) in provs or m.group(1).endswith(("Provider", "provider")):
            cats.add("override_with")
    if not cats and test_lint.ts009_hit(code, symbols):      # dấu hiệu TS009 mà không rơi vào loại nào ở trên → gộp vào Mock lớp lib
        cats.add("mock_lib")
    return cats


def audit_file(root, rel, text, cache):
    """→ ({loại: [số dòng…]}, số dòng được cho phép bằng real-stack: ignore)."""
    if test_lint.IGNORE_FILE.search(text) or test_lint.GENERATED.search(rel):
        return {}, 0
    src = text.splitlines()
    masked_text = test_lint.mask_code(text)
    masked = masked_text.splitlines()
    fake_async = test_lint.fake_async_lines(masked_text)      # điều khiển thời gian (fakeAsync) được phép từ 2026-11-13: không tính
    sp = test_lint.split_test_rel(rel)
    unit_dir = bool(sp) and sp[1] == "test"
    file_ok = bool(test_lint.REAL_IGNORE_FILE.search(text))
    symbols = test_lint.lib_symbols(root, test_lint.package_of(rel), cache)
    found, allowed = {}, 0
    for ln, line in enumerate(src, 1):
        code = masked[ln - 1] if ln <= len(masked) else re.sub(r"//.*$", "", line)
        cats = classify(code, symbols)
        if unit_dir and ln not in fake_async and not test_lint.RUN_ASYNC_RE.search(code) and (test_lint.DELAY_RE.search(code) or test_lint.SLEEP_RE.search(code)):
            m = test_lint.IGNORE.search(src[ln - 1]) or (test_lint.IGNORE.search(src[ln - 2]) if ln > 1 else None)
            if not (m and "TS002" in m.group(1)):
                cats.add("fixed_delay")
        if not cats:
            continue
        if file_ok or any(1 <= k <= len(src) and test_lint.REAL_IGNORE.search(src[k - 1]) for k in (ln, ln - 1)):
            allowed += 1
            continue
        for c in cats:
            found.setdefault(c, []).append(ln)
    return found, allowed


def collect(root):
    """Duyệt file .dart dưới test/ và integration_test/ của gốc + từng package → [(rel, path)] đã sắp xếp."""
    root = Path(root)
    pkgs = test_lint.workspace_pkgs(root)
    seen = {}
    for d in test_lint.scan_dirs(pkgs):
        base = root / d
        if not base.is_dir():
            continue
        for dirpath, subdirs, names in os.walk(base):
            subdirs[:] = [x for x in subdirs if x not in (".dart_tool", "build", ".git")]
            for n in names:
                if n.endswith(".dart"):
                    p = Path(dirpath, n)
                    seen[p.relative_to(root).as_posix()] = p
    return pkgs, sorted(seen.items())


def run_audit(root, top=15):
    root = Path(root)
    pkgs, files = collect(root)
    cache, rows, allowed_total = {}, [], 0
    for rel, path in files:
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        found, allowed = audit_file(root, rel, text, cache)
        allowed_total += allowed
        if found:
            rows.append({"path": rel, "total": sum(len(v) for v in found.values()),
                         "counts": {k: len(v) for k, v in found.items()},
                         "first_lines": {k: v[0] for k, v in found.items()}})
    rows.sort(key=lambda r: (-r["total"], r["path"]))
    by_cat = {k: sum(r["counts"].get(k, 0) for r in rows) for k, _ in CATEGORIES}
    total = len(files)
    easy = sorted(rows, key=lambda r: (r["total"], r["path"]))
    by_dir = {}
    for r in rows:
        d = os.path.dirname(r["path"])
        e = by_dir.setdefault(d, {"dir": d, "files": 0, "violations": 0})
        e["files"] += 1
        e["violations"] += r["total"]
    return {
        "root": str(root), "packages": pkgs, "total_files": total, "violating_files": len(rows),
        "ratio": round(len(rows) / total, 4) if total else 0.0,
        "total_violations": sum(r["total"] for r in rows), "allowed_by_ignore": allowed_total,
        "by_category": by_cat, "top": rows[:max(top, 0)],
        "convert_first": [r["path"] for r in easy[:5]],
        "convert_by_dir": sorted(by_dir.values(), key=lambda e: (e["violations"], e["dir"]))[:5],
    }


def render(rep):
    if not rep["total_files"]:
        return "Không tìm thấy file test nào (test/**.dart, integration_test/**.dart) – không có gì để kiểm kê."
    out = ["Kiểm kê test theo quy tắc \"chạy code thật, chỉ giả dữ liệu\" (TS009 trên TOÀN BỘ file hiện có)"]
    if rep["packages"]:
        out.append(f"Monorepo: gốc + {len(rep['packages'])} package")
    out.append(f"File test (.dart dưới test/, integration_test/): {rep['total_files']} · vi phạm: {rep['violating_files']} "
               f"({rep['ratio'] * 100:.1f}%) · tổng {rep['total_violations']} chỗ · đã cho phép (real-stack: ignore): {rep['allowed_by_ignore']}")
    out.append("Theo loại:")
    for k, label in CATEGORIES:
        out.append(f"  {rep['by_category'][k]:>5}  {label}")
    if rep["top"]:
        out.append(f"Top {len(rep['top'])} file nhiều vi phạm nhất (loại:dòng đầu):")
        for r in rep["top"]:
            detail = ", ".join(f"{k}:{r['first_lines'][k]}×{r['counts'][k]}" for k, _ in CATEGORIES if k in r["counts"])
            out.append(f"  {r['total']:>4}  {r['path']}  [{detail}]")
        out.append("Thứ tự chuyển gợi ý: file ÍT vi phạm nhất trước (thắng nhanh), hoặc trọn một thư mục/tính năng:")
        for p in rep["convert_first"]:
            out.append(f"  1) {p}")
        for e in rep["convert_by_dir"]:
            out.append(f"  thư mục {e['dir'] or '.'}: {e['files']} file, {e['violations']} chỗ")
        out.append("Hướng dẫn: skill flutter-testing → references/rule-migrate-real-stack.md. Lưu `--json` làm mốc; số vi phạm không được tăng.")
    else:
        out.append("Không có vi phạm.")
    return "\n".join(out)


def main(argv=None):
    ap = argparse.ArgumentParser(prog="dev test audit", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--json", action="store_true", help="in JSON cho máy đọc")
    ap.add_argument("--root", help="gốc dự án (mặc định: dự án hiện tại)")
    ap.add_argument("--top", type=int, default=15, help="số file xếp hạng (mặc định 15)")
    a = ap.parse_args(argv)
    root = a.root
    if not root:
        from config_loader import get_project_root
        root = get_project_root()
    rep = run_audit(root, a.top)
    print(json.dumps(rep, ensure_ascii=False, indent=2) if a.json else render(rep))
    return 0


if __name__ == "__main__":
    sys.exit(main())
