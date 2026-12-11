enum GameStatus {
  /// Waiting for the user to record their topic summary ("brain dump").
  setup,

  /// The microphone is on.
  recording,

  /// Waiting on the server (transcription, grading, speech).
  processing,

  /// A question is on screen and waiting for the user's spoken answer.
  awaitingAnswer,

  /// Every question has a final result.
  gameOver,
}

class SessionQuestion {
  final int id;
  final String text;

  const SessionQuestion({required this.id, required this.text});

  factory SessionQuestion.fromJson(Map<String, dynamic> json) =>
      SessionQuestion(id: json['id'] as int, text: json['text'] as String);
}

class QuestionOutcome {
  final bool passed;
  final bool skipped;
  final int attempts;
  final String feedback;

  const QuestionOutcome({
    required this.passed,
    required this.skipped,
    required this.attempts,
    required this.feedback,
  });
}

class GameState {
  final GameStatus status;
  final int? sessionId;
  final bool isReview;
  final double currentDecibels;
  final List<SessionQuestion> questions;
  final int currentIndex;

  /// Attempts already used on the current question.
  final int attemptsUsed;
  final int maxAttempts;

  /// Final results, keyed by question id.
  final Map<int, QuestionOutcome> outcomes;
  final String aiMessage;
  final String userTranscript;

  /// A problem to show the user (cleared on the next action).
  final String? error;

  const GameState({
    required this.status,
    required this.sessionId,
    required this.isReview,
    required this.currentDecibels,
    required this.questions,
    required this.currentIndex,
    required this.attemptsUsed,
    required this.maxAttempts,
    required this.outcomes,
    required this.aiMessage,
    required this.userTranscript,
    required this.error,
  });

  factory GameState.initial() => const GameState(
        status: GameStatus.setup,
        sessionId: null,
        isReview: false,
        currentDecibels: -60.0,
        questions: [],
        currentIndex: 0,
        attemptsUsed: 0,
        maxAttempts: 2,
        outcomes: {},
        aiMessage: "Ready to learn! Tap the mic and explain what we're studying today.",
        userTranscript: '',
        error: null,
      );

  bool get hasSession => sessionId != null;

  SessionQuestion? get currentQuestion =>
      currentIndex < questions.length ? questions[currentIndex] : null;

  int get correctCount => outcomes.values.where((o) => o.passed).length;

  double get currentPercentage =>
      questions.isEmpty ? 0.0 : correctCount / questions.length * 100;

  GameState copyWith({
    GameStatus? status,
    int? sessionId,
    bool? isReview,
    double? currentDecibels,
    List<SessionQuestion>? questions,
    int? currentIndex,
    int? attemptsUsed,
    int? maxAttempts,
    Map<int, QuestionOutcome>? outcomes,
    String? aiMessage,
    String? userTranscript,
    String? error,
    bool clearError = false,
  }) {
    return GameState(
      status: status ?? this.status,
      sessionId: sessionId ?? this.sessionId,
      isReview: isReview ?? this.isReview,
      currentDecibels: currentDecibels ?? this.currentDecibels,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      attemptsUsed: attemptsUsed ?? this.attemptsUsed,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      outcomes: outcomes ?? this.outcomes,
      aiMessage: aiMessage ?? this.aiMessage,
      userTranscript: userTranscript ?? this.userTranscript,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
