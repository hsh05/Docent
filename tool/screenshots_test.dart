// Renders the README screenshots into docs/screenshots/ using sample data.
//
// Run from the project root:  flutter test tool/screenshots_test.dart
//
// It lives outside test/ so that `flutter test` in CI does not run it.
import 'dart:io';

import 'package:docent/theme/app_themes.dart';
import 'package:docent/models/game_state.dart';
import 'package:docent/services/backend_service.dart';
import 'package:docent/state/game_state_notifier.dart';
import 'package:docent/ui/screens/auth_screen.dart';
import 'package:docent/ui/screens/main_navigation_screen.dart';
import 'package:docent/ui/screens/rank_up_screen.dart';
import 'package:docent/ui/screens/results_screen.dart';
import 'package:docent/ui/screens/settings_screen.dart';
import 'package:docent/models/player.dart';
import 'package:docent/services/settings_service.dart';
import 'package:docent/state/player_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_helpers.dart';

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

class _PresetProfile extends ProfileNotifier {
  @override
  PlayerProfile build() => _profile;

  @override
  Future<void> refresh() async {}
}

const _profile = PlayerProfile(
  points: 640,
  lifetimePoints: 1190,
  streak: 4,
  activeSprite: 'headphones',
  ownedSprites: ['student', 'beanie', 'headphones'],
  rating: 655,
  peakRating: 655,
  rank: RankInfo(tier: 'gold', division: 3, name: 'Gold III', floor: 600, nextAt: 700),
);

const _promotion = RatingChange(
  before: 588,
  after: 612,
  delta: 24,
  rankBefore: RankInfo(tier: 'silver', division: 1, name: 'Silver I', floor: 500, nextAt: 600),
  rankAfter: RankInfo(tier: 'gold', division: 3, name: 'Gold III', floor: 600, nextAt: 700),
  rankedUp: true,
  unlockedSprites: ['laurel'],
);

List<ShopItem> get _shop => [
  for (final (id, price) in const [
    ('student', 0),
    ('beanie', 150),
    ('headphones', 250),
    ('gradcap', 400),
    ('labcoat', 500),
    ('wizard', 600),
    ('crown', 1000),
    ('robot', 1200),
    ('cat', 1500),
    ('ghost', 2000),
  ])
    ShopItem(id: id, price: price, owned: _profile.ownedSprites.contains(id)),
  const ShopItem(id: 'laurel', price: null, owned: true, rank: 'gold'),
  const ShopItem(id: 'knight', price: null, owned: false, rank: 'diamond'),
  const ShopItem(id: 'dragon', price: null, owned: false, rank: 'master'),
];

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
      points: 140,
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
      points: 385,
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
      points: 610,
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
      points: 95,
    ),
  ],
);

const _insight =
    'Most of your missed questions ask why a mechanism produces its effect, not what it is. '
    'You name the right concept (scattering, wavelength, equilibrium) but stop before explaining '
    'the cause. Try finishing each answer with "...and that happens because...".';

final _boundaryKey = GlobalKey();

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  required Widget home,
  GameState? game,
  int tab = 0,
  String themeId = 'purple',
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
        profileProvider.overrideWith(_PresetProfile.new),
        shopProvider.overrideWith((ref) => _shop),
        initialSettingsProvider.overrideWithValue(AppSettings(themeId: themeId)),
      ],
      child: RepaintBoundary(
        key: _boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: robotoTheme(docentTheme(AppThemes.byId(themeId))),
          home: home,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));

  await savePng(tester, _boundaryKey, '$_outDir/$name.png', pixelRatio: _pixelRatio);

  // Unmount so the visualizer's animation stops before the test ends.
  await tester.pumpWidget(const SizedBox());
  debugDisableShadows = true;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Directory(_outDir).createSync(recursive: true);
    await loadTestFonts();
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
        outcomes: const {1: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: '', points: 90)},
        speaking: true,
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
          1: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: '', points: 90),
          2: QuestionOutcome(passed: true, skipped: false, attempts: 2, feedback: '', points: 35),
          3: QuestionOutcome(
            passed: false,
            skipped: false,
            attempts: 2,
            points: 10,
            feedback: "You didn't mention that sunlight has little violet and our eyes are less sensitive to it.",
          ),
          4: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: '', points: 80),
          5: QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: '', points: 108),
          6: QuestionOutcome(passed: false, skipped: true, attempts: 1, feedback: ''),
        },
        ratingChange: _promotion,
      ),
    );
  });

  testWidgets('rank up', (tester) async {
    await _shoot(tester, 'rank-up', home: const RankUpScreen(change: _promotion));
  });

  testWidgets('progress', (tester) async {
    await _shoot(tester, 'progress', home: const MainNavigationScreen(), tab: 2);
  });

  testWidgets('student shop', (tester) async {
    await _shoot(tester, 'student', home: const MainNavigationScreen(), tab: 1);
  });

  testWidgets('settings', (tester) async {
    await _shoot(tester, 'settings', home: const SettingsScreen(), themeId: 'ocean');
  });
}
