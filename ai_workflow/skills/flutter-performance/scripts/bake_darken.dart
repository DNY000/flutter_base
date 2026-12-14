// Tô sẵn ColorFilter.mode(màu, BlendMode.darken) vào ảnh PNG không alpha: mỗi kênh = min(pixel, màu).
// Sửa r0/g0/b0 thành màu lọc. Project nháp: dependencies: image: any → $FD run bin/main.dart in.png out.png
import 'dart:io';
import 'package:image/image.dart' as img;

// Bakes ColorFilter.mode(Color(0xffF2F0EC), BlendMode.darken) into an opaque image:
// for opaque src and dst, darken == per-channel min.
void main(List<String> a) {
  final src = img.decodePng(File(a[0]).readAsBytesSync())!;
  print('in: ${src.width}x${src.height} channels=${src.numChannels} hasAlpha=${src.hasAlpha}');
  const r0 = 0xF2, g0 = 0xF0, b0 = 0xEC;
  var changed = 0;
  for (final p in src) {
    final r = p.r.toInt(), g = p.g.toInt(), b = p.b.toInt();
    final nr = r < r0 ? r : r0, ng = g < g0 ? g : g0, nb = b < b0 ? b : b0;
    if (nr != r || ng != g || nb != b) changed++;
    p..r = nr..g = ng..b = nb;
  }
  File(a[1]).writeAsBytesSync(img.encodePng(src, level: 9));
  print('changed pixels: $changed / ${src.width * src.height}');
}
