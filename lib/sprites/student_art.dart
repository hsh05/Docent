import 'pixel_sprite.dart';

/// The AI student's body and poses, as pixel data on a 24x24 grid.
///
/// Palette keys (colours come from `sprite_catalog.dart`):
///   H hair       S skin       s skin shade   B body (hoodie)   D body shade
///   E eyes/ink   W white      M mouth        T tongue          K blush
///   P theme main Q theme dark G gold   R red  C light blue     Z light grey
///   O orange
///
/// Preview every pose and outfit with `flutter test tool/sprite_sheet_test.dart`,
/// which writes docs/sprites/sheet.png.

enum StudentPose { idle, listening, thinking, talking, correct, weak, wrong, skipped, won, lost, sleeping, streak }

const List<String> studentBase = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........HHHHHHHH........',
  '......HHHHHHHHHHHH......',
  '.....HHHHHHHHHHHHHH.....',
  '.....HHHHHHHHHHHHHH.....',
  '.....HHSSHHHHSSSSHH.....',
  '.....HSSSSSSSSSSSSH.....',
  '....SSSSSSSSSSSSSSSS....',
  '....SSSSSSSSSSSSSSSS....',
  '.....SKKSSSSSSSSKKS.....',
  '.....SSSSSSSSSSSSSS.....',
  '......SSSSSSSSSSSS......',
  '.......sSSSSSSSSs.......',
  '..........ssss..........',
  '.......BBBBDDBBBB.......',
  '......BBBBBDDBBBBB......',
  '.....BBBBBBBBBBBBBB.....',
  '.....BBBBBBBBBBBBBB.....',
  '.....BBBBDDDDDDBBBB.....',
  '.....BBBBDBBBBDBBBB.....',
  '.....BBBBDDDDDDBBBB.....',
];

// ---------------------------------------------------------------------------
// Faces
// ---------------------------------------------------------------------------

const _eyesOpen = [
  Patch(8, 10, ['WE', 'EE']),
  Patch(14, 10, ['WE', 'EE']),
];
final _eyesClosed = both(const Patch(8, 11, ['EE']));
const _eyesUp = [
  Patch(9, 9, ['WE', 'EE']),
  Patch(15, 9, ['WE', 'EE']),
];
final _eyesHappy = both(const Patch(7, 10, ['.EE.', 'E..E']));
final _eyesWide = both(const Patch(7, 9, ['WWW', 'WEW', 'WWW']));
const _eyesSad = [
  Patch(8, 10, ['E.', 'EE']),
  Patch(14, 10, ['.E', 'EE']),
];
const _eyesPuzzled = [
  Patch(8, 10, ['WE', 'EE']),
  Patch(7, 8, ['EE']), // raised brow
  Patch(14, 11, ['EE']), // squint
  Patch(14, 9, ['EE']),
];

const _smile = Patch(10, 13, ['M..M', '.MM.']);
const _mouthShut = Patch(11, 14, ['MM']);
const _mouthOpen = Patch(10, 13, ['MMMM', 'MTTM', '.MM.']);
const _grin = Patch(9, 13, ['MMMMMM', '.MTTM.']);
const _gasp = Patch(11, 13, ['MM', 'MM']);
const _frown = Patch(10, 13, ['.MM.', 'M..M']);
const _wobble = Patch(9, 14, ['.M.M.M', 'M.M.M.']);
const _flat = Patch(10, 14, ['MMMM']);

List<Patch> _face(List<Patch> eyes, Patch mouth) => [...eyes, mouth];

// ---------------------------------------------------------------------------
// Arms (left = viewer's left)
// ---------------------------------------------------------------------------

const _leftDown = Patch(3, 18, ['..B', 'BB.', 'BB.', 'BB.', 'SS.']);
final _rightDown = _leftDown.mirrored();
final _armsDown = [_leftDown, _rightDown];

final _holdingBook = [
  ...both(const Patch(4, 18, ['.B..', 'B...', 'B...', '.DDS'])),
  const Patch(8, 18, ['WWWWWWWW', 'WZZWWZZW', 'WWWWWWWW', 'WZZWWZZW', 'RRRRRRRR']),
];

const _handToEar = Patch(18, 10, ['..SS', '..SS', '..SS', '..B.', '..B.', '..B.', '..B.', '.B..', 'B...']);
const _handOnChin = Patch(14, 16, ['SS....', '.DD...', '..DDB.', '.....B']);
const _gestureHigh = Patch(1, 14, ['SS..', 'SS..', '.B..', '.B..', '..B.', '...B']);
const _gestureLow = Patch(1, 15, ['SS..', 'SS..', '.B..', '..B.', '...B']);
final _armsUp = both(const Patch(3, 12, ['SS.', 'SS.', '.B.', '.B.', '.B.', '..B', '..B']));
const _scratchHead = Patch(17, 5, [
  '..SS', '..SS', //
  '...B', '...B', '...B', '...B', '...B', '...B', '...B', '...B', '...B',
  '..B.', '.B..', '.B..',
]);
final _shrug = both(const Patch(0, 15, ['SS.....', '.B.....', '..BBBBB']));
final _handsOnCheeks = both(const Patch(3, 12, ['.SS', '.SS', '.B.', '.B.', '.B.', '.B.', '..B']));

// ---------------------------------------------------------------------------
// Effects (drawn in the margins, not moved by hops)
// ---------------------------------------------------------------------------

const _waveSmall = [
  Patch(22, 10, ['C', 'C']),
];
const _waveBig = [
  Patch(22, 9, ['C.', '.C', '.C', 'C.']),
];

const _dot1 = Patch(19, 5, ['Z']);
const _dot2 = Patch(20, 2, ['ZZ', 'ZZ']);
const _dot3 = Patch(22, 0, ['ZZ', 'ZZ']);

Patch _sparkle(int x, int y) => Patch(x, y, const ['.G.', 'GGG', '.G.']);
Patch _questionMark(int y) => Patch(21, y, const ['GGG', '..G', '.GG', '.G.', '...', '.G.']);

const _exclaim = Patch(1, 1, ['R', 'R', 'R', '.', 'R']);
const _sweat = Patch(20, 5, ['C.', 'CC', 'CC']);

Patch _zSmall(int x, int y) => Patch(x, y, const ['ZZZ', '.Z.', 'ZZZ']);
const _zBig = Patch(17, 0, ['ZZZZ', '..Z.', '.Z..', 'ZZZZ']);

final _flameA = both(const Patch(0, 4, ['.R.', 'RRR', 'ROR', 'OGO', '.O.']));
final _flameB = both(const Patch(0, 4, ['R..', '.RR', 'RRR', 'ROO', '.G.']));

const _confettiA = [
  Patch(1, 2, ['R']),
  Patch(21, 1, ['C']),
  Patch(0, 9, ['G']),
  Patch(22, 8, ['K']),
  Patch(6, 0, ['C']),
  Patch(17, 1, ['G']),
  Patch(2, 6, ['P']),
  Patch(23, 4, ['R']),
];
const _confettiB = [
  Patch(1, 4, ['G']),
  Patch(21, 3, ['R']),
  Patch(0, 11, ['C']),
  Patch(22, 10, ['P']),
  Patch(6, 2, ['K']),
  Patch(17, 3, ['C']),
  Patch(2, 8, ['R']),
  Patch(23, 6, ['G']),
];

// ---------------------------------------------------------------------------
// Poses
// ---------------------------------------------------------------------------

final Map<StudentPose, List<SpriteFrame>> studentPoses = {
  StudentPose.idle: [
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: _holdingBook, ms: 600),
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: _holdingBook, ms: 600, dy: 1),
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: _holdingBook, ms: 600),
    SpriteFrame(face: _face(_eyesClosed, _smile), arms: _holdingBook, ms: 140),
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: _holdingBook, ms: 600, dy: 1),
  ],
  StudentPose.listening: [
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: [_leftDown, _handToEar], fx: _waveSmall, ms: 350),
    SpriteFrame(face: _face(_eyesOpen, _smile), arms: [_leftDown, _handToEar], fx: _waveBig, ms: 350),
  ],
  StudentPose.thinking: [
    SpriteFrame(face: _face(_eyesUp, _flat), arms: [_leftDown, _handOnChin], fx: [_dot1], ms: 400),
    SpriteFrame(face: _face(_eyesUp, _flat), arms: [_leftDown, _handOnChin], fx: [_dot1, _dot2], ms: 400),
    SpriteFrame(face: _face(_eyesUp, _flat), arms: [_leftDown, _handOnChin], fx: [_dot1, _dot2, _dot3], ms: 500),
  ],
  StudentPose.talking: [
    SpriteFrame(face: _face(_eyesOpen, _mouthOpen), arms: [_gestureHigh, _rightDown], ms: 150),
    SpriteFrame(face: _face(_eyesOpen, _mouthShut), arms: [_gestureHigh, _rightDown], ms: 150),
    SpriteFrame(face: _face(_eyesOpen, _mouthOpen), arms: [_gestureLow, _rightDown], ms: 150),
    SpriteFrame(face: _face(_eyesOpen, _mouthShut), arms: [_gestureLow, _rightDown], ms: 150),
  ],
  StudentPose.correct: [
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: _armsUp, fx: [_sparkle(1, 3), _sparkle(19, 1)], ms: 250, dy: -1),
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: _armsUp, fx: [_sparkle(2, 1), _sparkle(20, 5)], ms: 250),
  ],
  StudentPose.weak: [
    SpriteFrame(face: _face(_eyesPuzzled, _wobble), arms: [_leftDown, _scratchHead], fx: [_questionMark(0)], ms: 450),
    SpriteFrame(face: _face(_eyesPuzzled, _wobble), arms: [_leftDown, _scratchHead], fx: [_questionMark(1)], ms: 450),
  ],
  StudentPose.wrong: [
    SpriteFrame(face: _face(_eyesWide, _gasp), arms: _handsOnCheeks, fx: const [_exclaim, _sweat], ms: 90, dx: -1),
    SpriteFrame(face: _face(_eyesWide, _gasp), arms: _handsOnCheeks, fx: const [_exclaim, _sweat], ms: 90, dx: 1),
    SpriteFrame(face: _face(_eyesWide, _gasp), arms: _handsOnCheeks, fx: const [_exclaim, _sweat], ms: 90, dx: -1),
    SpriteFrame(face: _face(_eyesWide, _gasp), arms: _handsOnCheeks, fx: const [_exclaim, _sweat], ms: 700),
    SpriteFrame(face: _face(_eyesWide, _frown), arms: _handsOnCheeks, fx: const [_sweat], ms: 500),
  ],
  StudentPose.skipped: [
    SpriteFrame(face: _face(_eyesClosed, _smile), arms: _shrug, ms: 600),
    SpriteFrame(face: _face(_eyesClosed, _smile), arms: _shrug, ms: 300, dy: -1),
  ],
  StudentPose.won: [
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: _armsUp, fx: _confettiA, ms: 250, dy: -1),
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: _armsUp, fx: _confettiB, ms: 250),
  ],
  StudentPose.lost: [
    SpriteFrame(
      face: _face(_eyesSad, _frown),
      arms: _armsDown,
      fx: const [
        Patch(15, 12, ['C']),
      ],
      ms: 500,
      dy: 1,
    ),
    SpriteFrame(
      face: _face(_eyesSad, _frown),
      arms: _armsDown,
      fx: const [
        Patch(15, 14, ['C']),
      ],
      ms: 500,
      dy: 1,
    ),
  ],
  StudentPose.sleeping: [
    SpriteFrame(face: _face(_eyesClosed, _mouthShut), arms: _armsDown, fx: [_zSmall(19, 6)], ms: 500),
    SpriteFrame(
      face: _face(_eyesClosed, _mouthShut),
      arms: _armsDown,
      fx: [_zSmall(19, 6), _zSmall(21, 3)],
      ms: 500,
      dy: 1,
    ),
    SpriteFrame(
      face: _face(_eyesClosed, _mouthShut),
      arms: _armsDown,
      fx: [_zSmall(19, 6), _zSmall(21, 3), _zBig],
      ms: 700,
    ),
  ],
  StudentPose.streak: [
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: [_leftDown, _armsUp[1]], fx: _flameA, ms: 180),
    SpriteFrame(face: _face(_eyesHappy, _grin), arms: [_leftDown, _armsUp[1]], fx: _flameB, ms: 180, dy: -1),
  ],
};
