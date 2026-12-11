// Renders the README screenshots into docs/screenshots/ using sample data.
//
// Run from the project root:  flutter test tool/screenshots_test.dart
//
// It lives outside test/ so that `flutter test` in CI does not run it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:docent/main.dart';
import 'package:docent/models/game_state.dart';
import 'package:docent/services/backend_service.dart';
import 'package:docent/state/game_state_notifier.dart';
import 'package:docent/ui/screens/auth_screen.dart';
import 'package:docent/ui/screens/main_navigation_screen.dart';
import 'package:docent/ui/screens/results_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _outDir = 'docs/screenshots';
const _phone = Size(390, 844);
const _pixelRatio = 2.0;

const _questions = [
  SessionQuestion(id: 1, text: 'Why does sunlight scatter when it enters the atmosphere?'),
  SessionQuestion(id: 2, text: 'Why is blue light scattered more than red light?'),
  SessionQuestion(id: 3, text: "If blue scatters most, why doesn't the sky look violet?"),
  SessionQuestion(id: 4, text: 'Why do sunsets look red and orange?'),
  SessionQuestion(id: 5, text: 'How would the sky look on a planet with no atmosphere?'),
  SessionQuestion(id: 6, text: 'Why are clouds white instead of blue?'),
];

class _PresetGame extends GameStateNotifier {
  _PresetGame(this.preset);

  final GameState preset;

  @override
  GameState build() => preset;
}

final _history = HistoryData(
  dueReviews: 3,
  sessions: const [
    SessionHistoryItem(
      sessionId: 5,
      isReview: true,
      date: '2026-12-10',
      topicPreview: 'Daily review: 3 questions',
      score: 67,
      passed: 2,
      answered: 3,
      total: 3,
    ),
    SessionHistoryItem(
      sessionId: 4,
      isReview: false,
      date: '2026-12-09',
      topicPreview: 'Why the sky is blue: Rayleigh scattering, wavelength and the sunset colors.',
      score: 67,
      passed: 4,
      answered: 6,
      total: 6,
    ),
    SessionHistoryItem(
      sessionId: 3,
      isReview: false,
      date: '2026-12-07',
      topicPreview: 'Photosynthesis: light reactions, the Calvin cycle and where the oxygen comes from.',
      score: 88,
      passed: 7,
      answered: 8,
      total: 8,
    ),
    SessionHistoryItem(
      sessionId: 2,
      isReview: false,
      date: '2026-12-04',
      topicPreview: 'Supply and demand: shifts versus movements along the curve, price ceilings.',
      score: 40,
      passed: 2,
      answered: 5,
      total: 5,
    ),
  ],
);

const _insight =
    'Most of your missed questions ask why a mechanism produces its effect, not what it is. '
    'You name the right concept (scattering, wavelength, equilibrium) but stop before explaining '
    'the cause. Try finishing each answer with "...and that happens because...".';

Future<void> _loadFonts() async {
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

final _boundaryKey = GlobalKey();

/// The app theme, with Roboto (Android's system font) named explicitly so text renders in tests.
ThemeData _theme() {
  const r = TextStyle(fontFamily: 'Roboto');
  const roboto = TextTheme(
    displayLarge: r, displayMedium: r, displaySmall: r,
    headlineLarge: r, headlineMedium: r, headlineSmall: r,
    titleLarge: r, titleMedium: r, titleSmall: r,
    bodyLarge: r, bodyMedium: r, bodySmall: r,
    labelLarge: r, labelMedium: r, labelSmall: r,
  );
  final theme = docentTheme();
  return theme.copyWith(
    textTheme: roboto.merge(theme.textTheme),
    primaryTextTheme: roboto.merge(theme.primaryTextTheme),
  );
}

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  required Widget home,
  GameState? game,
  int tab = 0,
}) async {
  tester.view
    ..physicalSize = _phone
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  debugDisableShadows = false;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateProvider.overrideWith(() => _PresetGame(game ?? GameState.initial())),
        historyProvider.overrideWith((ref) => _history),
        weaknessProvider.overrideWith((ref) => _insight),
        bottomNavProvider.overrideWith((ref) => tab),
      ],
      child: RepaintBoundary(
        key: _boundaryKey,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: _theme(), home: home),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));

  await tester.runAsync(() async {
    final boundary = _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_outDir/$name.png').writeAsBytes(png!.buffer.asUint8List());
  });

  // Unmount so the visualizer's animation stops before the test ends.
  await tester.pumpWidget(const SizedBox());
  debugDisableShadows = true;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Directory(_outDir).createSync(recursive: true);
    await _loadFonts();
  });

  testWidgets('sign in', (tester) async {
    await _shoot(tester, 'sign-in', home: const AuthScreen());
  });

  testWidgets('brain dump', (tester) async {
    await _shoot(
      tester,
      'brain-dump',
      home: const MainNavigationScreen(),
      game: GameState.initial().copyWith(status: GameStatus.recording, currentDecibels: -14),
    );
  });

  testWidgets('follow-up question', (tester) async {
    await _shoot(
      tester,
      'follow-up',
      home: const MainNavigationScreen(),
      game: GameState.initial().copyWith(
        status: GameStatus.awaitingAnswer,
        sessionId: 4,
        questions: _questions,
        currentIndex: 1,
        attemptsUsed: 1,
        outcomes: const {
          1: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: ''),
        },
        userTranscript: 'Because blue light is stronger, so the air bounces it around more.',
        aiMessage: "Stronger how, though? What's different about blue light that makes the air scatter it?",
      ),
    );
  });

  testWidgets('results', (tester) async {
    await _shoot(
      tester,
      'results',
      home: const ResultsScreen(),
      game: GameState.initial().copyWith(
        status: GameStatus.gameOver,
        sessionId: 4,
        questions: _questions,
        outcomes: const {
          1: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: ''),
          2: QuestionOutcome(passed: true, skipped: false, attempts: 2, feedback: ''),
          3: QuestionOutcome(
            passed: false,
            skipped: false,
            attempts: 2,
            feedback: "You didn't mention that sunlight has little violet and our eyes are less sensitive to it.",
          ),
          4: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: ''),
          5: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: ''),
          6: QuestionOutcome(passed: false, skipped: true, attempts: 1, feedback: ''),
        },
      ),
    );
  });

  testWidgets('progress', (tester) async {
    await _shoot(tester, 'progress', home: const MainNavigationScreen(), tab: 1);
  });
}
