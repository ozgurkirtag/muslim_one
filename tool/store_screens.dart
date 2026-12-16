import 'package:starter/main.dart';
// flutter test --no-pub tool/store_screens.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Render bilingual Play previews from app widgets', (t) async {
    await t.runAsync(() async {
      final bin = File(Platform.resolvedExecutable).parent;
      final fonts = Directory('${bin.path}/../../../../material_fonts');
      final path = Platform.environment['FLUTTER_ROOT'];
      final dir = path == null
          ? fonts.path
          : '$path/bin/cache/artifacts/material_fonts';
      for (final name in ['Roboto', 'MaterialIcons']) {
        final loader = FontLoader(name);
        for (final file
            in name == 'Roboto'
                ? ['Roboto-Regular.ttf', 'Roboto-Bold.ttf', 'Roboto-Medium.ttf']
                : ['MaterialIcons-Regular.otf']) {
          loader.addFont(
            File(
              '$dir/$file',
            ).readAsBytes().then((a) => ByteData.sublistView(a)),
          );
        }
        await loader.load();
      }
    });
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 760);
    addTearDown(t.view.reset);
    for (final lang in ['tr', 'en']) {
      for (final calendar in [false, true]) {
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: StarterApp(language: lang, preview: calendar),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
            'play/${lang == "tr" ? "tr-TR" : "en-US"}/images/${calendar ? "settings" : "home"}.png',
          );
          await file.create(recursive: true);
          await file.writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
        await t.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}
