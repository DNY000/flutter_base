import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

/// Dọn DỮ LIỆU TEST đã ghi lên API dev THẬT (POST/PUT/DELETE tạo bản ghi thật trên môi trường dev).
///
/// Cách dùng (xem thêm test/helpers/test_data_tracker_test.dart.example):
/// ```dart
/// test('tạo item', () async {
///   final data = useTestDataTracker();                // gọi ĐẦU thân test: addTearDown(cleanUp) tự gắn → không thể quên dọn
///   final name = testName('item');                    // "test-<runId>-item": nhận diện được là dữ liệu test
///   final id = await repo.create(name);
///   data.track('item $id', () => repo.delete(id));   // đăng ký NGAY sau khi tạo xong
///   ...
/// });
/// ```
/// Quy tắc: chỉ dùng tài khoản/dữ liệu test riêng; đăng ký cách xoá ngay sau mỗi lần tạo (kể cả khi assert phía sau có thể fail).
class TestDataTracker {
  final List<_Tracked> _items = [];

  /// Số tài nguyên đã đăng ký mà chưa dọn.
  int get pending => _items.length;

  /// Đăng ký tài nguyên vừa tạo kèm cách xoá. [description] xuất hiện trong báo lỗi nếu xoá thất bại.
  void track(String description, Future<void> Function() delete) => _items.add(_Tracked(description, delete));

  /// Chạy các hàm xoá theo THỨ TỰ NGƯỢC (tạo sau xoá trước). Hàm nào lỗi vẫn chạy tiếp các hàm còn lại; cuối cùng ném
  /// [TestDataCleanupException] liệt kê tài nguyên CÒN SÓT (không nuốt im lặng). Gọi lại không xoá lần hai ([pending] về 0).
  Future<void> cleanUp() async {
    final items = _items.reversed.toList();
    _items.clear();
    final failures = <String>[];
    for (final item in items) {
      try {
        await item.delete();
      } catch (e) {
        failures.add('${item.description}: $e');
      }
    }
    if (failures.isNotEmpty) throw TestDataCleanupException(failures);
  }
}

class _Tracked {
  const _Tracked(this.description, this.delete);
  final String description;
  final Future<void> Function() delete;
}

/// Một hay nhiều tài nguyên test KHÔNG xoá được – cần dọn tay (hoặc [sweepLeftovers] ở lần chạy sau).
class TestDataCleanupException implements Exception {
  TestDataCleanupException(this.leftovers);
  final List<String> leftovers;

  @override
  String toString() => 'Dọn dữ liệu test thất bại, còn sót ${leftovers.length} tài nguyên:\n  - ${leftovers.join('\n  - ')}';
}

/// Tạo tracker và gắn `addTearDown(cleanUp)` – gọi ở đầu thân `test` (hoặc trong hàm khởi tạo của `group`). Lỗi dọn làm test ĐỎ (cố ý, để không bỏ sót).
TestDataTracker useTestDataTracker() {
  final tracker = TestDataTracker();
  addTearDown(tracker.cleanUp);
  return tracker;
}

final _random = Random.secure();
String? _runId;

const _tsLen = 7; // giây Unix, base36, đệm 0 (đủ tới năm 2038+ rất lâu)
const _randLen = 3;

String _randomRunId() {
  const alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';
  final rand = List.generate(_randLen, (_) => alphabet[_random.nextInt(alphabet.length)]).join();
  return rand;
}

/// Tên tài nguyên test: `test-<thời điểm><ngẫu nhiên>-<base>`. Mỗi lần chạy (mỗi isolate) có runId riêng nên test song song không đụng nhau;
/// thời điểm (giờ THẬT) nằm trong tên để [sweepLeftovers] biết tên cũ bao lâu.
String testName(String base) => testNameAt(base, DateTime.now());

/// Như [testName] nhưng với thời điểm tạo chỉ định (dùng để dựng tên "cũ" khi test [sweepLeftovers]).
String testNameAt(String base, DateTime createdAt) {
  _runId ??= _randomRunId();
  final ts = (createdAt.millisecondsSinceEpoch ~/ 1000).toRadixString(36).padLeft(_tsLen, '0');
  return 'test-$ts${_runId!}-$base';
}

final _testNameRe = RegExp('^test-([0-9a-z]{$_tsLen})[0-9a-z]{$_randLen}-.+');

/// true nếu [s] đúng dạng do [testName] sinh – script dọn sót chỉ được xoá những tên khớp hàm này.
bool isTestName(String s) => _testNameRe.hasMatch(s);

DateTime? _createdAt(String s) {
  final m = _testNameRe.firstMatch(s);
  if (m == null) return null;
  final secs = int.tryParse(m.group(1)!, radix: 36);
  return secs == null ? null : DateTime.fromMillisecondsSinceEpoch(secs * 1000);
}

/// Dọn SÓT của lần chạy trước bị kill (không kịp tearDown): xoá mọi tên khớp [isTestName] và cũ hơn [olderThan].
/// Mặc định KHÔNG chạy tự động – chỉ gọi có chủ đích (vd. một script/`setUpAll` riêng của dự án).
/// [list] trả tên tài nguyên hiện có (API dev thật); [delete] xoá theo tên. Trả danh sách đã xoá; lỗi xoá được gom và ném ở cuối.
Future<List<String>> sweepLeftovers({
  required Future<List<String>> Function() list,
  required Future<void> Function(String name) delete,
  Duration olderThan = const Duration(hours: 6),
}) async {
  final cutoff = DateTime.now().subtract(olderThan);
  final deleted = <String>[];
  final failures = <String>[];
  for (final name in await list()) {
    final created = _createdAt(name);
    if (created == null || !created.isBefore(cutoff)) continue; // không phải tên test / còn mới (có thể của lần chạy đang chạy)
    try {
      await delete(name);
      deleted.add(name);
    } catch (e) {
      failures.add('$name: $e');
    }
  }
  if (failures.isNotEmpty) throw TestDataCleanupException(failures);
  return deleted;
}
