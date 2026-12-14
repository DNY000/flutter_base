// Dùng: $FD run vm_timeline.dart <ws-uri> clear|analyze  (analyze ghi timeline.json ở thư mục hiện tại)
import 'dart:async';
import 'dart:convert';
import 'dart:io';

late WebSocket ws;
var _id = 0;
final _pending = <String, Completer<dynamic>>{};

Future<dynamic> call(String method, [Map<String, dynamic>? params]) {
  final key = '${_id++}';
  final c = Completer<dynamic>();
  _pending[key] = c;
  ws.add(jsonEncode({'jsonrpc': '2.0', 'id': key, 'method': method, 'params': params ?? {}}));
  return c.future;
}

double pct(List<double> xs, double p) {
  if (xs.isEmpty) return 0;
  final s = [...xs]..sort();
  return s[((s.length - 1) * p).round()];
}

Future<void> main(List<String> args) async {
  ws = await WebSocket.connect(args[0]).timeout(const Duration(seconds: 5));
  ws.listen((m) {
    final j = jsonDecode(m as String);
    _pending.remove(j['id'])?.complete(j);
  });
  if (args[1] == 'clear') {
    await call('setVMTimelineFlags', {'recordedStreams': ['Dart', 'Embedder', 'GC']});
    await call('clearVMTimeline');
    print('timeline cleared');
  } else {
    final res = (await call('getVMTimeline'))['result'];
    final events = (res['traceEvents'] as List).cast<Map<String, dynamic>>();
    File('timeline.json').writeAsStringSync(jsonEncode(res));
    // Collect complete (X) and begin/end (B/E) durations by name, per frame.
    final durByName = <String, List<double>>{};
    final open = <String, List<int>>{};
    final frames = <Map<String, dynamic>>[];
    for (final e in events) {
      final name = e['name'] as String? ?? '';
      final ph = e['ph'];
      final key = '${e['tid']}|$name';
      double? dur;
      int? start;
      if (ph == 'X') {
        dur = (e['dur'] as num).toDouble() / 1000;
        start = (e['ts'] as num).toInt();
      } else if (ph == 'B') {
        open.putIfAbsent(key, () => []).add((e['ts'] as num).toInt());
      } else if (ph == 'E') {
        final st = open[key];
        if (st != null && st.isNotEmpty) {
          start = st.removeLast();
          dur = ((e['ts'] as num).toInt() - start) / 1000;
        }
      }
      if (dur == null) continue;
      durByName.putIfAbsent(name, () => []).add(dur);
      if (name == 'Animator::BeginFrame' || name == 'Frame' || name == 'Rasterizer::DoDraw' || name == 'GPURasterizer::Draw') {
        frames.add({'name': name, 'ts': start, 'dur': dur});
      }
    }
    String fmt(String n) {
      final xs = durByName[n];
      if (xs == null) return '$n: -';
      final over = xs.where((d) => d > 16.7).length;
      return '$n: n=${xs.length} p50=${pct(xs, .5).toStringAsFixed(1)}ms p90=${pct(xs, .9).toStringAsFixed(1)}ms max=${pct(xs, 1).toStringAsFixed(1)}ms >16.7ms=$over';
    }
    print('events: ${events.length}');
    for (final n in ['Animator::BeginFrame', 'Frame', 'BUILD', 'LAYOUT', 'UPDATE_COMPOSITING_BITS', 'PAINT', 'COMPOSITING', 'FINALIZE TREE', 'Rasterizer::DoDraw', 'GPURasterizer::Draw', 'CollectNewGeneration', 'CollectOldGeneration']) {
      if (durByName.containsKey(n)) print(fmt(n));
    }
    print('\nTop 15 slowest events (by max):');
    final top = durByName.entries.map((e) => MapEntry(e.key, pct(e.value, 1))).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final e in top.take(15)) {
      print('  ${e.value.toStringAsFixed(1).padLeft(7)}ms  ${e.key}  (n=${durByName[e.key]!.length})');
    }
  }
  await ws.close();
}
