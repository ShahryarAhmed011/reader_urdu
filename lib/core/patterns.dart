import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

import 'assets.dart';

/// Rasterises the seamless pattern tiles so they can be tiled over letters.
/// Returns one image per entry of [patternNames].
Future<List<ui.Image>> loadPatterns() async {
  const tile = 96.0, scale = 2.0;
  final images = <ui.Image>[];
  for (final name in patternNames) {
    final info = await vg.loadPicture(SvgAssetLoader(patternSvg(name)), null);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..scale(scale)
      ..drawPicture(info.picture);
    final picture = recorder.endRecording();
    images.add(
      await picture.toImage((tile * scale).round(), (tile * scale).round()),
    );
    picture.dispose();
    info.picture.dispose();
  }
  return images;
}
