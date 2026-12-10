// Renders SVG files to PNG for review. Usage:
//   OUT=/some/dir FILES="a.svg,b.svg" flutter test tool/render_svgs.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('render svgs', (tester) async {
    final out = Platform.environment['OUT']!;
    final files = Platform.environment['FILES']!.split(',');
    await tester.runAsync(() async {
      for (final f in files) {
        final info = await vg.loadPicture(
          SvgStringLoader(File(f).readAsStringSync()),
          null,
        );
        final w = info.size.width, h = info.size.height;
        final k = 400 / h;
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder)
          ..drawRect(
            ui.Rect.fromLTWH(0, 0, w * k, h * k),
            ui.Paint()..color = const ui.Color(0xFFFBFAF6),
          )
          ..scale(k)
          ..drawPicture(info.picture);
        final image = await recorder.endRecording().toImage(
          (w * k).round(),
          (h * k).round(),
        );
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final name = f.replaceAll('/', '_').replaceAll('.svg', '.png');
        File('$out/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
      }
    });
  });
}
