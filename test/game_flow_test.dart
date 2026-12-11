import 'package:docent/models/game_state.dart';
import 'package:docent/services/audio_player_service.dart';
import 'package:docent/services/audio_recorder_service.dart';
import 'package:docent/services/backend_service.dart';
import 'package:docent/state/game_state_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _questions = [
  SessionQuestion(id: 10, text: 'Why is the sky blue?'),
  SessionQuestion(id: 11, text: 'Why are sunsets red?'),
];

class _SilentPlayer extends AudioPlayerService {
  @override
  Future<void> playFile(String filePath) async {}
  @override
  Future<void> stopAudio() async {}
  @override
  void dispose() {}
}

class _SilentRecorder extends AudioRecorderService {
  @override
  void dispose() {}
}

class _FakeBackend extends BackendService {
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
    );
  }
}

ProviderContainer _container() {
  final container = ProviderContainer(overrides: [
    backendServiceProvider.overrideWithValue(_FakeBackend()),
    audioPlayerServiceProvider.overrideWithValue(_SilentPlayer()),
    audioServiceProvider.overrideWithValue(_SilentRecorder()),
  ]);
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
    container.read(gameStateProvider.notifier).startReviewSession(
          const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''),
        );
    final state = container.read(gameStateProvider);
    expect(state.status, GameStatus.awaitingAnswer);
    expect(state.isReview, isTrue);
    expect(state.currentQuestion?.id, 10);
  });

  test('skipping every question advances and ends the game', () async {
    final container = _container();
    final notifier = container.read(gameStateProvider.notifier);
    notifier.startReviewSession(
      const SessionData(sessionId: 1, questions: _questions, maxAttempts: 2, summary: ''),
    );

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
}
