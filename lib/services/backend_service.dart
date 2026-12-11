import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/game_state.dart';
import '../models/player.dart';

/// Override at build time, e.g. for a local backend:
/// flutter run --dart-define=DOCENT_API_URL=http://10.0.2.2:8000
const String _apiRoot = String.fromEnvironment('DOCENT_API_URL', defaultValue: 'https://docent-um0q.onrender.com');

/// A request failed with a message that is safe to show to the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class SessionData {
  final int sessionId;
  final List<SessionQuestion> questions;
  final int maxAttempts;
  final String summary;

  const SessionData({
    required this.sessionId,
    required this.questions,
    required this.maxAttempts,
    required this.summary,
  });

  factory SessionData.fromJson(Map<String, dynamic> json) => SessionData(
    sessionId: json['session_id'] as int,
    questions: (json['questions'] as List).map((q) => SessionQuestion.fromJson(q as Map<String, dynamic>)).toList(),
    maxAttempts: json['max_attempts'] as int? ?? 2,
    summary: json['transcript_summary'] as String? ?? '',
  );
}

class AnswerResult {
  final int questionId;
  final String verdict;
  final bool passed;
  final bool isFinal;
  final int attempts;
  final String reply;
  final String transcript;
  final String feedback;
  final SessionQuestion? nextQuestion;
  final bool sessionComplete;
  final String? audioPath;

  /// 0-10 grade of the explanation; null when skipped.
  final int? strength;
  final int pointsEarned;
  final bool firstTry;

  /// The player's points and streak after this answer (null if the server sent none).
  final PlayerProfile? profile;

  /// Set on the answer that finishes a study session.
  final RatingChange? ratingChange;

  const AnswerResult({
    required this.questionId,
    required this.verdict,
    required this.passed,
    required this.isFinal,
    required this.attempts,
    required this.reply,
    required this.transcript,
    required this.feedback,
    required this.nextQuestion,
    required this.sessionComplete,
    required this.audioPath,
    this.strength,
    this.pointsEarned = 0,
    this.firstTry = false,
    this.profile,
    this.ratingChange,
  });
}

class SessionHistoryItem {
  final int sessionId;
  final bool isReview;
  final String date;
  final String topicPreview;
  final double score;
  final int passed;
  final int answered;
  final int total;
  final int points;
  final int? ratingDelta;

  const SessionHistoryItem({
    required this.sessionId,
    required this.isReview,
    required this.date,
    required this.topicPreview,
    required this.score,
    required this.passed,
    required this.answered,
    required this.total,
    this.points = 0,
    this.ratingDelta,
  });

  factory SessionHistoryItem.fromJson(Map<String, dynamic> json) => SessionHistoryItem(
    sessionId: json['session_id'] as int,
    isReview: json['kind'] == 'review',
    date: json['date'] as String? ?? '',
    topicPreview: json['topic_preview'] as String? ?? '',
    score: (json['score'] as num).toDouble(),
    passed: json['passed'] as int,
    answered: json['answered'] as int? ?? json['total'] as int,
    total: json['total'] as int,
    points: json['points'] as int? ?? 0,
    ratingDelta: json['rating_delta'] as int?,
  );
}

class HistoryData {
  final List<SessionHistoryItem> sessions;
  final int dueReviews;

  const HistoryData({required this.sessions, required this.dueReviews});
}

class BackendService {
  static const _tokenKey = 'auth_token';
  static const _timeout = Duration(seconds: 90);

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _token;

  Uri _uri(String path) => Uri.parse('$_apiRoot/api$path');

  Map<String, String> get _authHeaders => {'Authorization': 'Bearer $_token'};

  bool get hasToken => _token != null;

  // ---------------------------------------------------------------------------
  // Plumbing
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } on FormatException {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body ?? {};
    }
    final detail = body?['detail'];
    final message = detail is String
        ? detail
        : response.statusCode == 401
        ? 'Your session expired. Please sign in again.'
        : 'Server error (${response.statusCode}). Please try again.';
    throw ApiException(message, response.statusCode);
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      return _decode(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException('No connection to the server. Check your internet.');
    } on http.ClientException catch (e) {
      throw ApiException('Connection problem: ${e.message}');
    }
  }

  Future<Map<String, dynamic>> _sendMultipart(http.MultipartRequest request) =>
      _send(() async => http.Response.fromStream(await request.send()));

  void _requireToken() {
    if (_token == null) throw const ApiException('Please sign in first.', 401);
  }

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  Future<void> loadToken() async {
    _token = await _storage.read(key: _tokenKey);
  }

  Future<void> logout() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  Future<void> register(String username, String password) async {
    await _send(() => http.post(_uri('/auth/register'), body: {'username': username, 'password': password}));
  }

  Future<void> login(String username, String password) async {
    final json = await _send(() => http.post(_uri('/auth/login'), body: {'username': username, 'password': password}));
    _token = json['access_token'] as String;
    await _storage.write(key: _tokenKey, value: _token);
  }

  /// True if the stored token is still accepted by the server.
  Future<bool> validateToken() async {
    if (_token == null) return false;
    try {
      await _send(() => http.get(_uri('/users/me'), headers: _authHeaders));
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await logout();
        return false;
      }
      rethrow;
    }
  }

  /// Render's free tier sleeps; poll the health check until it answers.
  /// Returns null on success, or an error message.
  Future<String?> wakeUpServer() async {
    String lastError = 'Unknown network error';
    for (int i = 0; i < 3; i++) {
      try {
        final response = await http.get(_uri('/health')).timeout(const Duration(seconds: 60));
        if (response.statusCode != 502 && response.statusCode != 503) return null;
        lastError = 'Server error: ${response.statusCode}';
      } catch (e) {
        lastError = 'Could not reach the server.';
        debugPrint('wakeUpServer: $e');
      }
      await Future.delayed(const Duration(seconds: 2));
    }
    return lastError;
  }

  // ---------------------------------------------------------------------------
  // Sessions
  // ---------------------------------------------------------------------------

  Future<SessionData> startSession(String audioFilePath) async {
    _requireToken();
    final request = http.MultipartRequest('POST', _uri('/sessions/start'))
      ..headers.addAll(_authHeaders)
      ..files.add(await http.MultipartFile.fromPath('audio_file', audioFilePath));
    return SessionData.fromJson(await _sendMultipart(request));
  }

  Future<AnswerResult> answerQuestion(int sessionId, int questionId, String audioFilePath) async {
    _requireToken();
    final request = http.MultipartRequest('POST', _uri('/sessions/$sessionId/questions/$questionId/answer'))
      ..headers.addAll(_authHeaders)
      ..files.add(await http.MultipartFile.fromPath('audio_file', audioFilePath));
    return _parseAnswer(await _sendMultipart(request));
  }

  Future<AnswerResult> skipQuestion(int sessionId, int questionId) async {
    _requireToken();
    final json = await _send(
      () => http.post(_uri('/sessions/$sessionId/questions/$questionId/skip'), headers: _authHeaders),
    );
    return _parseAnswer(json);
  }

  Future<AnswerResult> _parseAnswer(Map<String, dynamic> json) async {
    String? audioPath;
    final audio = json['audio_base64'] as String?;
    if (audio != null && audio.isNotEmpty) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/docent_reply_${DateTime.now().millisecondsSinceEpoch}.mp3');
      await file.writeAsBytes(base64Decode(audio));
      audioPath = file.path;
    }
    final next = json['next_question'];
    return AnswerResult(
      questionId: json['question_id'] as int,
      verdict: json['verdict'] as String,
      passed: json['passed'] as bool,
      isFinal: json['final'] as bool,
      attempts: json['attempts'] as int,
      reply: json['reply'] as String? ?? '',
      transcript: json['transcript'] as String? ?? '',
      feedback: json['feedback'] as String? ?? '',
      nextQuestion: next == null ? null : SessionQuestion.fromJson(next as Map<String, dynamic>),
      sessionComplete: json['session_complete'] as bool? ?? false,
      audioPath: audioPath,
      strength: json['strength'] as int?,
      pointsEarned: json['points_earned'] as int? ?? 0,
      firstTry: json['first_try'] as bool? ?? false,
      profile: json.containsKey('points') ? PlayerProfile.fromJson(json) : null,
      ratingChange: json['rating_change'] == null
          ? null
          : RatingChange.fromJson(json['rating_change'] as Map<String, dynamic>),
    );
  }

  /// Returns null when nothing is due.
  Future<SessionData?> startDailyReview() async {
    _requireToken();
    final json = await _send(() => http.post(_uri('/sessions/daily-review'), headers: _authHeaders));
    if (json['session_id'] == null) return null;
    return SessionData.fromJson(json);
  }

  // ---------------------------------------------------------------------------
  // Progress
  // ---------------------------------------------------------------------------

  Future<HistoryData> getHistory() async {
    _requireToken();
    final json = await _send(() => http.get(_uri('/users/history'), headers: _authHeaders));
    final sessions = (json['history'] as List? ?? [])
        .map((item) => SessionHistoryItem.fromJson(item as Map<String, dynamic>))
        .toList();
    return HistoryData(sessions: sessions, dueReviews: json['due_reviews'] as int? ?? 0);
  }

  Future<PlayerProfile> getProfile() async {
    _requireToken();
    return PlayerProfile.fromJson(await _send(() => http.get(_uri('/users/me'), headers: _authHeaders)));
  }

  Future<List<ShopItem>> getShop() async {
    _requireToken();
    final json = await _send(() => http.get(_uri('/shop'), headers: _authHeaders));
    return (json['items'] as List? ?? []).map((i) => ShopItem.fromJson(i as Map<String, dynamic>)).toList();
  }

  Future<PlayerProfile> buySprite(String id) async {
    _requireToken();
    return PlayerProfile.fromJson(await _send(() => http.post(_uri('/shop/$id/buy'), headers: _authHeaders)));
  }

  Future<PlayerProfile> equipSprite(String id) async {
    _requireToken();
    return PlayerProfile.fromJson(await _send(() => http.post(_uri('/shop/$id/equip'), headers: _authHeaders)));
  }

  Future<String> fetchWeaknessInsight() async {
    _requireToken();
    final json = await _send(() => http.get(_uri('/users/weakness-insight'), headers: _authHeaders));
    return json['insight'] as String? ?? 'Keep studying to unlock insights.';
  }
}
