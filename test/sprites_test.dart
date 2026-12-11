import 'package:docent/sprites/pixel_sprite.dart';
import 'package:docent/sprites/sprite_catalog.dart';
import 'package:docent/sprites/student_art.dart';
import 'package:docent/theme/app_themes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every pose has frames', () {
    for (final pose in StudentPose.values) {
      expect(studentPoses[pose], isNotEmpty, reason: pose.name);
    }
  });

  test('every skin, pose and theme composes on the grid with known colors', () {
    for (final skin in spriteCatalog) {
      for (final theme in AppThemes.all) {
        final look = skin.look(theme);
        for (final frames in studentPoses.values) {
          for (final frame in frames) {
            final grid = composeFrame(look, frame);
            expect(grid.length, kSpriteSize);
            for (final row in grid) {
              expect(row.length, kSpriteSize);
              for (final key in row.whereType<String>()) {
                expect(look.palette.containsKey(key), isTrue, reason: '${skin.id}: no color for "$key"');
              }
            }
          }
        }
      }
    }
  });

  test('catalog ids are unique and include the free student', () {
    final ids = spriteCatalog.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.first, 'student');
    expect(skinById('nope').id, 'student');
  });
}
