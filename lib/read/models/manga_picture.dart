import 'dart:ui' show ColorFilter;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:komga_reader/common/global_constant.dart';

class MangaPicture {
  static const presets = <String, Map<String, int>>{
    '原图': {},
    '清晰': {'black': 10, 'white': 248},
    '纸质': {'warmth': 36, 'contrast': -8, 'saturation': -12},
    '夜读': {'brightness': -20, 'contrast': -36, 'warmth': 28, 'saturation': -18},
  };

  final Map<String, int> values;
  MangaPicture(this.values);

  factory MangaPicture.load(String seriesId) {
    final data = GlobalConstant.instance.commonBox.get('mangaPicture/$seriesId') as Map?;
    return MangaPicture(data?.cast<String, int>() ?? const {});
  }

  Future<void> save(String seriesId) {
    final box = GlobalConstant.instance.commonBox;
    final key = 'mangaPicture/$seriesId';
    return values.isEmpty ? box.delete(key) : box.put(key, values);
  }

  late final String preset = presets.keys.firstWhere((name) => mapEquals(values, presets[name]), orElse: () => '自定义');

  static int _neutral(String key) => key == 'white' ? 255 : 0;
  int operator [](String key) => values[key] ?? _neutral(key);

  MangaPicture change(String key, int value) {
    final next = {...values, key: value};
    if (value == _neutral(key)) next.remove(key);
    return MangaPicture(next);
  }

  late final ColorFilter? filter = values.isEmpty ? null : _filter();

  ColorFilter _filter() {
    final contrast = 1 + this['contrast'] / 100;
    final saturation = this['gray'] == 1 ? 0.0 : 1 + this['saturation'] / 100;
    final warmth = this['warmth'] / 100;
    final invert = this['invert'] == 1;
    // 先映射黑白场，再围绕中灰调整对比度。矩阵偏移量按 0～255 计算。
    final scale = 255 * contrast / (this['white'] - this['black']);
    final offset = 127.5 * (1 - contrast) - this['black'] * scale;
    final gain = invert ? -scale : scale;
    final bias = (invert ? 255 - offset : offset) + 255 * this['brightness'] / 100;
    final r = .2126 * (1 - saturation);
    final g = .7152 * (1 - saturation);
    final b = .0722 * (1 - saturation);
    final red = 1 + .32 * warmth.clamp(-1, 0);
    final green = 1 - .12 * warmth.abs();
    final blue = 1 - .35 * warmth.clamp(0, 1);
    // dart format off
    return ColorFilter.matrix([
      (r + saturation) * gain * red, g * gain * red, b * gain * red, 0, bias * red,
      r * gain * green, (g + saturation) * gain * green, b * gain * green, 0, bias * green,
      r * gain * blue, g * gain * blue, (b + saturation) * gain * blue, 0, bias * blue,
      0, 0, 0, 1, 0,
    ]);
    // dart format on
  }
}
