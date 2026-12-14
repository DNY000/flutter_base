// Đếm saveLayer của SVG: không tối ưu (như SvgPicture.asset) vs đã biên dịch (vector_graphics_compiler).
// Chạy trong project nháp có pubspec: dependencies: vector_graphics_compiler: any
//   $FD run bin/main.dart path/a.svg path/b.svg   (FD = dart đi kèm Flutter)
import 'dart:io';
import 'package:vector_graphics_compiler/vector_graphics_compiler.dart';

int count(VectorInstructions v, DrawCommandType t) => v.commands.where((c) => c.type == t).length;

void main(List<String> files) {
  final ok = initializePathOpsFromFlutterCache();
  final tess = initializeTessellatorFromFlutterCache();
  print('pathops=$ok tessellator=$tess');
  for (final f in files) {
    final xml = File(f).readAsStringSync();
    final raw = parseWithoutOptimizers(xml, key: f);
    final opt = parse(xml, key: f, enableMaskingOptimizer: true, enableClippingOptimizer: true, enableOverdrawOptimizer: true);
    print('${f.split('/').last.padRight(22)} saveLayer: ${count(raw, DrawCommandType.saveLayer)} -> ${count(opt, DrawCommandType.saveLayer)}   clip: ${count(raw, DrawCommandType.clip)} -> ${count(opt, DrawCommandType.clip)}   mask: ${count(raw, DrawCommandType.mask)} -> ${count(opt, DrawCommandType.mask)}');
  }
}
