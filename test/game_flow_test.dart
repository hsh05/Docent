import 'package:docent/models/game_state.dart';
import 'package:docent/models/player.dart';
import 'package:docent/services/audio_player_service.dart';
import 'package:docent/services/audio_recorder_service.dart';
import 'package:docent/services/backend_service.dart';
import 'package:docent/services/sfx_service.dart';
import 'package:docent/state/game_state_notifier.dart';
import 'package:docent/sprites/student_art.dart';
import 'package:docent/state/player_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _questions = [
  SessionQuestion(id: 10, text: 'Why is the sky blue?'),
  SessionQuestion(id: 11, text: 'Why are sunsets red?'),
];

class _SilentPlayer extends AudioPlayerService {
  @override
  Future<void> playFile(String filePath, {Duration delay = Duration.zero}) async {}
  @override
  Future<void> stopAudio() async {}
  @override
  void dispose() {}
}

class _SilentSfx extends SfxService {
  final played = <Sfx>[];

  @override
  Future<void> play(Sfx sound) async => played.add(sound);
  @override
  void dispose() {}
}

class _SilentRecorder extends AudioRecorderService {
  @override
  void dispose() {}
}

const _promotion = RatingChange(
  before: 590,
  after: 612,
  delta: 22,
  rankBefore: RankInfo(tier: 'silver', division: 1, name: 'Silver I', floor: 500, nextAt: 600),
  rankAfter: RankInfo(tier: 'gold', division: 3, name: 'Gold III', floor: 600, nextAt: 700),
  rankedUp: true,
  unlockedSprites: ['laurel'],
);

class _FakeBackend extends BackendService {
  final RatingChange? ratingChange;

  _FakeBackend({this.ratingChange});

  @override
  Future<AnswerResult> skipQuestion(int sessionId, int questionId) async {
    final index = _questions.indexWhere((q) => q.id == questionId);
    final next = index + 1 < _questions.length ? _questions[index + 1] : null;
    return AnswerResult(
      questionId: questionId,
      verdict: 'skipped',
      passed: false,
      isFinal: true,
      attempts: 1,
      reply: next == null ? 'Done.' : 'Next question: ${next.text}',
      transcript: '',
      feedback: 'Skipped.',
      nextQuestion: next,
      sessionComplete: next == null,
      audioPath: null,
      ratingChange: next == null ? ratingChange : null,
    );
  }
}

ProviderContainer _container({RatingChange? ratingChange, _SilentSfx? sfx}) {
  final container = ProviderContainer(
    overrides: [
      sfxServiceProvider.overrideWith((ref) => sfx ?? _SilentSfx()),
      backendServiceProvider.overrideWithValue(_FakeBackend(ratingChange: ratingChange)),
      audioPlayerServiceProvider.overrideWithValue(_SilentPlayer()),
      audioServiceProvider.overrideWithValue(_SilentRecorder()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('initial state is setup with no session', () {
    final state = GameState.initial();
    expect(state.status, GameStatus.setup);
    expect(state.hasSession, isFalse);
    expect(state.currentPercentage, 0);
  });

  test('review session starts awaiting the first answer', () {
    final container = _container();
    container
        .read(gameStateProvider.notifier)
        .startReviewSession(const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''));
    final state = container.read(gameStateProvider);
    expect(state.status, GameStatus.awaitingAnswer);
    expect(state.isReview, isTrue);
    expect(state.currentQuestion?.id, 10);
  });

  test('skipping every question advances and ends the game', () async {
    final container = _container();
    final notifier = container.read(gameStateProvider.notifier);
    notifier.startReviewSession(const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''));

    await notifier.skipQuestion();
    var state = container.read(gameStateProvider);
    expect(state.status, GameStatus.awaitingAnswer);
    expect(state.currentQuestion?.id, 11);
    expect(state.outcomes[10]?.skipped, isTrue);

    await notifier.skipQuestion();
    state = container.read(gameStateProvider);
    expect(state.status, GameStatus.gameOver);
    expect(state.correctCount, 0);
    expect(state.outcomes.length, 2);
  });

  test('the student reacts to a skip, then the session ends on the right pose', () async {
    final container = _container();
    final notifier = container.read(gameStateProvider.notifier);
    notifier.startReviewSession(const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''));
    expect(container.read(gameStateProvider).pose, StudentPose.idle);

    await notifier.skipQuestion();
    expect(container.read(gameStateProvider).pose, StudentPose.skipped);

    await notifier.skipQuestion();
    final state = container.read(gameStateProvider);
    expect(state.reaction, isNull);
    expect(state.pose, StudentPose.lost);
  });

  test('a promotion at the end of a session is kept for the results and plays the rank-up sound', () async {
    final sfx = _SilentSfx();
    final container = _container(ratingChange: _promotion, sfx: sfx);
    final notifier = container.read(gameStateProvider.notifier);
    notifier.startReviewSession(const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''));

    await notifier.skipQuestion();
    expect(container.read(gameStateProvider).ratingChange, isNull);
    await notifier.skipQuestion();

    final state = container.read(gameStateProvider);
    expect(state.status, GameStatus.gameOver);
    expect(state.ratingChange?.rankAfter.name, 'Gold III');
    expect(sfx.played.last, Sfx.rankup);

    notifier.startReviewSession(const SessionData(sessionId: 2, questions: _questions, maxAttempts: 2, summary: ''));
    expect(container.read(gameStateProvider).ratingChange, isNull);
  });

  test('rank info parses from the server and reports progress', () {
    final profile = PlayerProfile.fromJson({
      'points': 5,
      'rating': 650,
      'peak_rating': 700,
      'rank': {'tier': 'gold', 'division': 3, 'name': 'Gold III', 'floor': 600, 'next_at': 700},
    });
    expect(profile.rank.name, 'Gold III');
    expect(profile.rank.progress(profile.rating), 0.5);
    expect(PlayerProfile.fromJson({}).rank.name, 'Bronze III');

    const master = RankInfo(tier: 'master', division: 0, name: 'Master', floor: 1500);
    expect(master.progress(2000), 1);

    final change = RatingChange.fromJson({
      'before': 210,
      'after': 190,
      'delta': -20,
      'rank_before': {'tier': 'bronze', 'division': 1, 'name': 'Bronze I', 'floor': 200, 'next_at': 300},
      'rank_after': {'tier': 'bronze', 'division': 2, 'name': 'Bronze II', 'floor': 100, 'next_at': 200},
      'ranked_up': false,
      'unlocked_sprites': [],
    });
    expect(change.rankedDown, isTrue);
  });

  test('pose follows the game status', () {
    final base = GameState.initial();
    expect(base.pose, StudentPose.idle);
    expect(base.copyWith(speaking: true).pose, StudentPose.talking);
    expect(base.copyWith(status: GameStatus.recording).pose, StudentPose.listening);
    expect(base.copyWith(status: GameStatus.processing).pose, StudentPose.thinking);
    expect(base.copyWith(reaction: StudentPose.correct, speaking: true).pose, StudentPose.correct);

    final won = base.copyWith(
      status: GameStatus.gameOver,
      questions: _questions,
      outcomes: {
        10: const QuestionOutcome(passed: true, skipped: false, attempts: 1, feedback: '', points: 80),
        11: const QuestionOutcome(passed: true, skipped: false, attempts: 2, feedback: '', points: 40),
      },
    );
    expect(won.pose, StudentPose.won);
    expect(won.sessionPoints, 120);
  });
}
