import 'package:flutter/material.dart';

import '../theme/app_themes.dart';
import 'pixel_sprite.dart';
import 'student_art.dart';

enum SpriteKind { outfit, character }

/// One item in the sprite shop. Prices live on the server
/// (backend/gamification.py); ids must match it.
class SpriteSkin {
  final String id;
  final String name;
  final SpriteKind kind;
  final List<Patch> under;
  final List<Patch> over;

  /// Colours that replace the defaults (hex keys from [_basePalette]).
  final Map<String, Color> palette;

  const SpriteSkin({
    required this.id,
    required this.name,
    this.kind = SpriteKind.outfit,
    this.under = const [],
    this.over = const [],
    this.palette = const {},
  });

  /// The colours to draw this skin with under [theme]. Unless a skin overrides
  /// them, the hoodie (B/D) follows the app theme.
  SpriteLook look(AppThemeSpec theme) => SpriteLook(
    base: studentBase,
    under: under,
    over: over,
    palette: {..._basePalette, 'B': theme.primary, 'D': theme.shade, 'P': theme.primary, 'Q': theme.shade, ...palette},
  );
}

const Map<String, Color> _basePalette = {
  'H': Color(0xFF3B2A55),
  'S': Color(0xFFFFD9B8),
  's': Color(0xFFE8B894),
  'E': Color(0xFF2A2140),
  'W': Color(0xFFFFFFFF),
  'M': Color(0xFF2A2140),
  'T': Color(0xFFFF8FA3),
  'K': Color(0xFFFF9EAF),
  'G': Color(0xFFFFC94D),
  'g': Color(0xFFD9A12B),
  'R': Color(0xFFFF6B6B),
  'r': Color(0xFFC94A4A),
  'C': Color(0xFF7FD4FF),
  'Z': Color(0xFFCFC9E6),
  'O': Color(0xFFFF9F43),
  'N': Color(0xFF3D4FBF),
  'n': Color(0xFF2B3A8C),
  'k': Color(0xFF4A4563),
  'j': Color(0xFF34304A),
};

final _noEars = both(const Patch(4, 10, ['_', '_']));

final List<SpriteSkin> spriteCatalog = [
  const SpriteSkin(id: 'student', name: 'Student'),
  const SpriteSkin(
    id: 'beanie',
    name: 'Beanie',
    over: [
      Patch(5, 2, [
        '......WW......',
        '...RRRRRRRR...',
        '..RRRRRRRRRR..',
        '.RRRRRRRRRRRR.',
        'RRRRRRRRRRRRRR',
        'rrrrrrrrrrrrrr',
      ]),
    ],
  ),
  SpriteSkin(
    id: 'headphones',
    name: 'Headphones',
    over: both(
      const Patch(3, 3, [
        '.....ZZZZ',
        '...ZZ....',
        '..Z......',
        '.Z.......',
        '.Z.......',
        '.Z.......',
        'ZPP......',
        'ZPP......',
        'ZPP......',
        'ZPP......',
      ]),
    ),
  ),
  const SpriteSkin(
    id: 'gradcap',
    name: 'Graduate',
    over: [
      Patch(3, 1, [
        '.....kkkkkkkk.....',
        '..kkkkkkkkkkkkkk..',
        'kkkkkkkkkkkkkkkkGG',
        '....jjjjjjjjjj...G',
        '...jjjjjjjjjjjj..G',
        '.................G',
        '................GG',
      ]),
    ],
  ),
  const SpriteSkin(
    id: 'labcoat',
    name: 'Lab coat',
    palette: {'B': Color(0xFFF2F0FA), 'D': Color(0xFFC9C4DD)},
    under: [
      Patch(11, 17, ['QQ', 'PP', 'PP', 'PP']),
    ],
  ),
  const SpriteSkin(
    id: 'wizard',
    name: 'Wizard',
    over: [
      Patch(4, 0, [
        '.......NN.......',
        '......NNNN......',
        '.....NNGNNN.....',
        '....NNNNNNNN....',
        '...NNNNNNGNNN...',
        '..NNNGNNNNNNNN..',
        'nnnnnnnnnnnnnnnn',
      ]),
    ],
  ),
  const SpriteSkin(
    id: 'crown',
    name: 'Royalty',
    over: [
      Patch(7, 1, ['G...GG...G', 'GG.GGGG.GG', 'GGGRGGRGGG', 'gggggggggg']),
    ],
  ),
  SpriteSkin(
    id: 'robot',
    name: 'Robot',
    kind: SpriteKind.character,
    palette: const {
      'H': Color(0xFF7D879E),
      'S': Color(0xFFB8C0D2),
      's': Color(0xFF8A93A8),
      'E': Color(0xFF5CF2FF),
      'W': Color(0xFF1B2233),
      'M': Color(0xFF3A4152),
      'T': Color(0xFF3A4152),
      'K': Color(0xFFFF6B6B),
    },
    over: [
      const Patch(11, 1, ['RR', 'ZZ', 'ZZ']),
      ...both(const Patch(4, 10, ['Z', 'Z'])),
    ],
  ),
  SpriteSkin(
    id: 'cat',
    name: 'Cat',
    kind: SpriteKind.character,
    palette: const {'H': Color(0xFFE0893A), 'S': Color(0xFFF5B26B), 's': Color(0xFFD98E45), 'K': Color(0xFFFF8FA3)},
    under: _noEars,
    over: [
      ...both(const Patch(5, 1, ['H..', 'HH.', 'HKH', 'HHH'])),
      ...both(const Patch(2, 12, ['ZZZ'])),
      ...both(const Patch(3, 14, ['ZZZ'])),
    ],
  ),
  SpriteSkin(
    id: 'ghost',
    name: 'Ghost',
    kind: SpriteKind.character,
    palette: const {
      'H': Color(0xFFECEAF7),
      'S': Color(0xFFECEAF7),
      's': Color(0xFFC9C4DD),
      'B': Color(0xFFECEAF7),
      'D': Color(0xFFC9C4DD),
    },
    under: [
      ..._noEars,
      const Patch(5, 23, ['_._._._._._._.']),
    ],
  ),

  // Rank rewards: unlocked by reaching a tier, not bought (ids match RANK_SPRITES in backend/ranked.py).
  SpriteSkin(
    id: 'laurel',
    name: 'Champion',
    over: [
      ...both(const Patch(3, 3, ['..g', '.gG', 'gG.', 'G..', 'gG.', '.G.'])),
      const Patch(10, 16, ['r..r', '.rr.', '.GG.', '.gg.']),
    ],
  ),
  const SpriteSkin(
    id: 'knight',
    name: 'Knight',
    palette: {'Z': Color(0xFFB9C3D6), 'k': Color(0xFF6B7690), 'C': Color(0xFF7FE7FF)},
    over: [
      Patch(4, 0, [
        '......CCCC......',
        '.......CC.......',
        '.....ZZZZZZ.....',
        '...ZZZZZZZZZZ...',
        '..ZZZZZZZZZZZZ..',
        '.ZZZZZZZZZZZZZZ.',
        'ZZZZZZZZZZZZZZZZ',
        'Zkkkkkkkkkkkkkkk',
        'Z..............Z',
        'Z..............Z',
        'Z..............Z',
        'Z..............Z',
        'Zk............kZ',
      ]),
    ],
  ),
  SpriteSkin(
    id: 'dragon',
    name: 'Dragon',
    kind: SpriteKind.character,
    palette: const {
      'H': Color(0xFF2E7D4F),
      'S': Color(0xFF6CD38A),
      's': Color(0xFF3E9E5C),
      'K': Color(0xFFFFB347),
      'Z': Color(0xFFFFF1C9),
      'O': Color(0xFFFF8A3D),
    },
    under: [
      ...both(const Patch(1, 16, ['..O', '.OO', 'OOO', '.OO', '..O'])),
    ],
    over: [
      ...both(const Patch(5, 1, ['Z..', 'ZZ.', '.ZZ'])),
    ],
  ),
];

SpriteSkin skinById(String? id) => spriteCatalog.firstWhere((s) => s.id == id, orElse: () => spriteCatalog.first);

/// The student in a pose, wearing a skin, coloured for a theme.
class StudentSprite extends StatelessWidget {
  final StudentPose pose;
  final String skinId;
  final AppThemeSpec theme;
  final double size;
  final bool still;

  const StudentSprite({
    super.key,
    required this.pose,
    required this.skinId,
    required this.theme,
    this.size = 96,
    this.still = false,
  });

  @override
  Widget build(BuildContext context) =>
      PixelSprite(look: skinById(skinId).look(theme), frames: studentPoses[pose]!, size: size, still: still);
}
