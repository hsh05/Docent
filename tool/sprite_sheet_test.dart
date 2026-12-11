// Renders every student pose (all frames), outfit, character and theme into
// docs/sprites/sheet.png, for reviewing sprite art without running the app.
//
// Run from the project root:  flutter test tool/sprite_sheet_test.dart
//
// The art itself is data in lib/sprites/; edit it there and re-run this.
import 'package:docent/sprites/pixel_sprite.dart';
import 'package:docent/sprites/sprite_catalog.dart';
import 'package:docent/sprites/student_art.dart';
import 'package:docent/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_helpers.dart';

const _out = 'docs/sprites/sheet.png';
const _sprite = 96.0;
const _theme = AppThemes.purple;

final _key = GlobalKey();

Widget _cell(Widget sprite, String label) => Container(
  width: _sprite + 12,
  padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
  decoration: BoxDecoration(color: _theme.surface, borderRadius: BorderRadius.circular(10)),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      sprite,
      Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFFCFC9E6))),
    ],
  ),
);

Widget _heading(String text) => Padding(
  padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
  child: Text(
    text,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white),
  ),
);

Widget _sheet() {
  final student = skinById('student').look(_theme);
  return DefaultTextStyle(
    style: const TextStyle(fontFamily: 'Roboto', fontSize: 13, color: Colors.white70),
    child: Container(
      color: _theme.background,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _heading('Poses (every frame, left to right)'),
          for (final pose in StudentPose.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: Text(pose.name, style: const TextStyle(color: Colors.white70)),
                  ),
                  for (final (i, frame) in studentPoses[pose]!.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _cell(
                        PixelSprite(look: student, frames: [frame], size: _sprite, still: true),
                        '${i + 1}: ${frame.ms}ms',
                      ),
                    ),
                ],
              ),
            ),
          _heading('Outfits and characters (idle, correct)'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final skin in spriteCatalog) ...[
                _cell(
                  StudentSprite(pose: StudentPose.idle, skinId: skin.id, theme: _theme, size: _sprite, still: true),
                  skin.name,
                ),
                _cell(
                  StudentSprite(pose: StudentPose.correct, skinId: skin.id, theme: _theme, size: _sprite, still: true),
                  skin.name,
                ),
              ],
            ],
          ),
          _heading('Default student in each theme'),
          Wrap(
            spacing: 6,
            children: [
              for (final theme in AppThemes.all)
                _cell(
                  StudentSprite(pose: StudentPose.talking, skinId: 'student', theme: theme, size: _sprite, still: true),
                  theme.name,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(loadTestFonts); // real async: file reads hang inside testWidgets' fake clock

  testWidgets('sprite sheet', (tester) async {
    tester.view
      ..physicalSize = const Size(780, 2300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: robotoTheme(docentTheme()),
        home: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(key: _key, child: _sheet()),
          ),
        ),
      ),
    );
    await savePng(tester, _key, _out);
  });
}
