// Shared by the tools that render images from widgets (screenshots, sprite sheet).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads Roboto and the Material icons from the Flutter SDK so text renders in
/// tests (instead of the boxy test font).
Future<void> loadTestFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? _flutterRootFromExecutable();
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> load(String name) async =>
      ByteData.sublistView(await File('$fonts/$name').readAsBytes());

  await (FontLoader('Roboto')
        ..addFont(load('roboto-regular.ttf'))
        ..addFont(load('roboto-medium.ttf'))
        ..addFont(load('roboto-bold.ttf'))
        ..addFont(load('roboto-italic.ttf')))
      .load();
  await (FontLoader('MaterialIcons')..addFont(load('materialicons-regular.otf'))).load();
}

String _flutterRootFromExecutable() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (!Directory('${dir.path}/bin/cache').existsSync()) {
    if (dir.parent.path == dir.path) throw StateError('Set FLUTTER_ROOT to your Flutter SDK');
    dir = dir.parent;
  }
  return dir.path;
}

/// [theme] with Roboto (Android's system font) named explicitly so text renders in tests.
ThemeData robotoTheme(ThemeData theme) {
  const r = TextStyle(fontFamily: 'Roboto');
  const roboto = TextTheme(
    displayLarge: r, displayMedium: r, displaySmall: r,
    headlineLarge: r, headlineMedium: r, headlineSmall: r,
    titleLarge: r, titleMedium: r, titleSmall: r,
    bodyLarge: r, bodyMedium: r, bodySmall: r,
    labelLarge: r, labelMedium: r, labelSmall: r,
  );
  return theme.copyWith(
    textTheme: roboto.merge(theme.textTheme),
    primaryTextTheme: roboto.merge(theme.primaryTextTheme),
  );
}

/// Writes what is inside the [RepaintBoundary] with [key] to a PNG file.
Future<void> savePng(WidgetTester tester, GlobalKey key, String path, {double pixelRatio = 1}) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).parent.createSync(recursive: true);
    await File(path).writeAsBytes(png!.buffer.asUint8List());
  });
}
