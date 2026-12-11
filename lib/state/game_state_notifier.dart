import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/game_state.dart';
import '../services/audio_player_service.dart';
import '../services/audio_recorder_service.dart';
import '../services/backend_service.dart';
import '../services/sfx_service.dart';
import '../sprites/student_art.dart';
import 'player_state.dart';

final audioServiceProvider = Provider<AudioRecorderService>((ref) {
  final service = AudioRecorderService();
  ref.onDispose(service.dispose);
  return service;
});

final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  final service = AudioPlayerService();
  ref.onDispose(service.dispose);
  return service;
});

final backendServiceProvider = Provider<BackendService>((ref) => BackendService());

final historyProvider = FutureProvider<HistoryData>((ref) {
  return ref.read(backendServiceProvider).getHistory();
});

final weaknessProvider = FutureProvider<String>((ref) {
  return ref.read(backendServiceProvider).fetchWeaknessInsight();
});

final gameStateProvider = NotifierProvider<GameStateNotifier, GameState>(GameStateNotifier.new);

final bottomNavProvider = StateProvider<int>((ref) => 0);

/// Clears everything tied to the signed-in user (call on logout / login).
void resetUserState(WidgetRef ref) {
  ref.invalidate(historyProvider);
  ref.invalidate(weaknessProvider);
  ref.invalidate(bottomNavProvider);
  ref.invalidate(profileProvider);
  ref.invalidate(shopProvider);
  ref.read(gameStateProvider.notifier).resetGame();
}

class GameStateNotifier extends Notifier<GameState> {
  late AudioRecorderService _recorder;
  late AudioPlayerService _player;
  late BackendService _backend;
  String? _lastReplyPath;
  Timer? _reactionTimer;

  /// How long the student reacts before it starts talking.
  static const reactionTime = Duration(milliseconds: 1400);

  @override
  GameState build() {
    _recorder = ref.read(audioServiceProvider);
    _player = ref.read(audioPlayerServiceProvider);
    _backend = ref.read(backendServiceProvider);
    _player.speaking.addListener(_onSpeaking);
    ref.onDispose(() {
      _reactionTimer?.cancel();
      _player.speaking.removeListener(_onSpeaking);
    });
    return GameState.initial();
  }

  void _onSpeaking() => state = state.copyWith(speaking: _player.speaking.value);

  bool get canRecord => state.status == GameStatus.setup || state.status == GameStatus.awaitingAnswer;

  /// Mic button: start recording, or stop and submit.
  Future<void> toggleRecording() async {
    if (state.status == GameStatus.recording) {
      await _stopAndSubmit();
    } else if (canRecord) {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    await _player.stopAudio();
    final started = await _recorder.startRecording(
      onAmplitudeChanged: (db) {
        if (state.status == GameStatus.recording) {
          state = state.copyWith(currentDecibels: db);
        }
      },
    );
    state = started
        ? state.copyWith(status: GameStatus.recording, currentDecibels: -60.0, userTranscript: '', clearError: true)
        : state.copyWith(error: 'Microphone unavailable. Check the app\'s microphone permission.');
  }

  Future<void> _stopAndSubmit() async {
    final path = await _recorder.stopRecording();
    final returnStatus = state.hasSession ? GameStatus.awaitingAnswer : GameStatus.setup;

    if (path == null) {
      state = state.copyWith(
        status: returnStatus,
        currentDecibels: -60.0,
        error: 'Recording failed. Please try again.',
      );
      return;
    }

    state = state.copyWith(status: GameStatus.processing, currentDecibels: -60.0, clearError: true);
    try {
      if (state.hasSession) {
        final question = state.currentQuestion!;
        _applyResult(await _backend.answerQuestion(state.sessionId!, question.id, path));
      } else {
        _beginSession(await _backend.startSession(path), isReview: false);
      }
    } on ApiException catch (e) {
      state = state.copyWith(status: returnStatus, error: e.message);
    } catch (e) {
      debugPrint('Submit failed: $e');
      state = state.copyWith(status: returnStatus, error: 'Something went wrong. Please try again.');
    } finally {
      _deleteQuietly(path);
    }
  }

  /// "I don't know": give up on the current question.
  Future<void> skipQuestion() async {
    final question = state.currentQuestion;
    if (state.status != GameStatus.awaitingAnswer || question == null) return;

    await _player.stopAudio();
    state = state.copyWith(status: GameStatus.processing, clearError: true);
    try {
      _applyResult(await _backend.skipQuestion(state.sessionId!, question.id));
    } on ApiException catch (e) {
      state = state.copyWith(status: GameStatus.awaitingAnswer, error: e.message);
    }
  }

  void _beginSession(SessionData data, {required bool isReview}) {
    final first = data.questions.first.text;
    state = GameState.initial().copyWith(
      status: GameStatus.awaitingAnswer,
      sessionId: data.sessionId,
      isReview: isReview,
      questions: data.questions,
      maxAttempts: data.maxAttempts,
      aiMessage: isReview
          ? 'Daily review! First question: $first'
          : "Okay, I've got my notes ready. First question: $first",
    );
  }

  /// Which pose and sound greet [result].
  (StudentPose, Sfx) _reactionFor(AnswerResult result) {
    if (result.verdict == 'skipped') return (StudentPose.skipped, Sfx.wrong);
    if (!result.isFinal) {
      return result.verdict == 'partial' ? (StudentPose.weak, Sfx.weak) : (StudentPose.wrong, Sfx.wrong);
    }
    if (result.passed) {
      final onAStreak = result.firstTry && (result.profile?.streak ?? 0) >= 3;
      return onAStreak ? (StudentPose.streak, Sfx.streak) : (StudentPose.correct, Sfx.correct);
    }
    return (StudentPose.wrong, Sfx.wrong);
  }

  void _react(StudentPose pose, int points) {
    _reactionTimer?.cancel();
    state = state.copyWith(reaction: pose, lastPoints: points);
    _reactionTimer = Timer(reactionTime, () => state = state.copyWith(clearReaction: true, lastPoints: 0));
  }

  void _applyResult(AnswerResult result) {
    if (result.profile != null) ref.read(profileProvider.notifier).update(result.profile!);

    if (result.audioPath != null) {
      _deleteQuietly(_lastReplyPath);
      _lastReplyPath = result.audioPath;
      _player.playFile(result.audioPath!, delay: reactionTime);
    }

    if (!result.isFinal) {
      final (pose, sound) = _reactionFor(result);
      ref.read(sfxServiceProvider).play(sound);
      state = state.copyWith(
        status: GameStatus.awaitingAnswer,
        attemptsUsed: result.attempts,
        aiMessage: result.reply,
        userTranscript: result.transcript,
      );
      _react(pose, 0);
      return;
    }

    final outcomes = Map<int, QuestionOutcome>.from(state.outcomes)
      ..[result.questionId] = QuestionOutcome(
        passed: result.passed,
        skipped: result.verdict == 'skipped',
        attempts: result.attempts,
        feedback: result.feedback,
        points: result.pointsEarned,
        strength: result.strength,
      );

    final next = result.nextQuestion;
    final nextIndex = next == null ? -1 : state.questions.indexWhere((q) => q.id == next.id);

    final over = result.sessionComplete || nextIndex < 0;
    state = state.copyWith(
      status: over ? GameStatus.gameOver : GameStatus.awaitingAnswer,
      outcomes: outcomes,
      currentIndex: nextIndex < 0 ? state.currentIndex : nextIndex,
      attemptsUsed: 0,
      aiMessage: result.reply,
      userTranscript: result.transcript,
      ratingChange: result.ratingChange,
    );

    final sfx = ref.read(sfxServiceProvider);
    if (over) {
      final rankedUp = result.ratingChange?.rankedUp ?? false;
      sfx.play(rankedUp ? Sfx.rankup : (state.currentPercentage >= GameState.passMark ? Sfx.won : Sfx.lost));
      _reactionTimer?.cancel();
      state = state.copyWith(clearReaction: true, lastPoints: result.pointsEarned);
    } else {
      final (pose, sound) = _reactionFor(result);
      sfx.play(sound);
      _react(pose, result.pointsEarned);
    }
  }

  void startReviewSession(SessionData data) => _beginSession(data, isReview: true);

  void resetGame() {
    _reactionTimer?.cancel();
    _player.stopAudio();
    if (state.status == GameStatus.recording) {
      _recorder.stopRecording().then(_deleteQuietly);
    }
    state = GameState.initial();
  }

  void _deleteQuietly(String? path) {
    if (path == null) return;
    File(path).delete().catchError((Object _) => File(path));
  }
}
