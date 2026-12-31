import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

Future<ui.Rect> detectMargins(ui.Image image) async {
  final size = ui.Size(image.width.toDouble(), image.height.toDouble());
  final scale = math.min(1.0, 512 / size.longestSide);
  final w = math.max(1, (size.width * scale).round());
  final h = math.max(1, (size.height * scale).round());
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Offset.zero & size,
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.low,
  );
  final picture = recorder.endRecording();
  ui.Image? thumbnail;
  final Uint8List pixels;
  try {
    thumbnail = await picture.toImage(w, h);
    pixels = (await thumbnail.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
  } finally {
    thumbnail?.dispose();
    picture.dispose();
  }

  return _scan(pixels, w, h, size);
}

Future<List<num>> writeThumbnail(Uint8List bytes, String path) async {
  late ui.Size size;
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (width, height) {
      size = ui.Size(width.toDouble(), height.toDouble());
      return width > height
          ? ui.TargetImageSize(width: math.min(512, width))
          : ui.TargetImageSize(height: math.min(512, height));
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
      final w = image.width, h = image.height;
      final rect = _scan(pixels, w, h, size);
      await _writeJpeg(pixels, w, h, path);
      return [size.width.toInt(), size.height.toInt(), rect.left, rect.top, rect.right, rect.bottom];
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

Future<void> _writeJpeg(Uint8List pixels, int width, int height, String path) => Isolate.run(() {
  final image = img.Image.fromBytes(width: width, height: height, bytes: pixels.buffer, numChannels: 4);
  File(path).writeAsBytesSync(img.encodeJpg(image, quality: 72));
});

ui.Rect _scan(Uint8List pixels, int w, int h, ui.Size size) {
  // 按叠在白纸上的亮度判断。略过少量噪点，遇到内容留回 1%。
  int edge(int start, int step, int stride, int length, int depth) {
    final noise = (length * .005).floor();
    for (var n = 0; n < depth * .15; n++, start += step) {
      var ink = 0;
      for (var i = start, j = 0; j < length; i += stride, j++) {
        final light = pixels[i] * 3 + pixels[i + 1] * 6 + pixels[i + 2];
        final alpha = pixels[i + 3];
        final dark = (2550 - light) * alpha > 150 * 255;
        if (dark && ++ink > noise) {
          return math.max(0, n - (depth * .01).ceil());
        }
      }
    }
    return 0;
  }

  final row = 4 * w;
  final left = edge(0, 4, row, h, w);
  final right = edge(row - 4, -4, row, h, w);
  final top = edge(0, row, 4, w, h);
  final bottom = edge(row * (h - 1), -row, 4, w, h);
  return ui.Rect.fromLTRB(
    left * size.width / w,
    top * size.height / h,
    (w - right) * size.width / w,
    (h - bottom) * size.height / h,
  );
}
