import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/game_state.dart';
import '../../sprites/sprite_catalog.dart';
import '../../sprites/student_art.dart';
import '../../state/game_state_notifier.dart';
import '../../state/player_state.dart';
import '../widgets/audio_visualizer.dart';
import '../../sprites/rank_badge.dart';
import 'rank_up_screen.dart';
import 'results_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _confirmEndSession(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End this session?'),
        content: const Text('Questions you already answered are saved. The rest stay unanswered.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('End session')),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(gameStateProvider.notifier).resetGame();
      ref.invalidate(historyProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<GameState>(gameStateProvider, (previous, next) {
      if (next.status == GameStatus.gameOver && previous?.status != GameStatus.gameOver) {
        ref.invalidate(historyProvider);
        ref.invalidate(weaknessProvider);
        final navigator = Navigator.of(context);
        navigator.push(MaterialPageRoute(builder: (_) => const ResultsScreen()));
        final change = next.ratingChange;
        if (change != null && change.rankedUp) navigator.push(RankUpScreen.route(change));
      }
    });

    final gameState = ref.watch(gameStateProvider);
    final notifier = ref.read(gameStateProvider.notifier);
    final colors = Theme.of(context).colorScheme;

    final isRecording = gameState.status == GameStatus.recording;
    final isProcessing = gameState.status == GameStatus.processing;
    final isGameOver = gameState.status == GameStatus.gameOver;
    final inSession = gameState.hasSession && !isGameOver;
    final question = gameState.currentQuestion;

    final buttonColor = isGameOver
        ? Colors.blueAccent
        : isRecording
        ? Colors.redAccent
        : colors.primary;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_outlined, color: Colors.white54),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
        actions: [
          if (inSession)
            IconButton(
              tooltip: 'End session',
              icon: const Icon(Icons.close, color: Colors.white54),
              onPressed: isProcessing ? null : () => _confirmEndSession(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  // Header
                  if (inSession) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StatChip(
                          icon: gameState.isReview ? Icons.psychology : Icons.analytics,
                          label: gameState.isReview
                              ? 'Review'
                              : 'Score: ${gameState.currentPercentage.toStringAsFixed(0)}%',
                        ),
                        _StatChip(icon: Icons.stars, label: '+${gameState.sessionPoints}'),
                        _StatChip(
                          icon: Icons.quiz,
                          label: 'Q ${gameState.currentIndex + 1}/${gameState.questions.length}',
                        ),
                      ],
                    ),
                    if (question != null) ...[
                      const SizedBox(height: 16),
                      _QuestionCard(
                        question: question.text,
                        attemptsUsed: gameState.attemptsUsed,
                        maxAttempts: gameState.maxAttempts,
                      ),
                    ],
                  ] else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const _StatChip(icon: Icons.upload_file, label: 'Brain Dump'),
                        _StatChip(icon: Icons.stars, label: '${ref.watch(profileProvider).points} pts'),
                      ],
                    ),

                  // The AI student and its line
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final spriteSize = (constraints.maxHeight * 0.45).clamp(72.0, 168.0);
                        return Column(
                          children: [
                            const SizedBox(height: 8),
                            _Student(size: spriteSize, pose: gameState.pose, points: gameState.lastPoints),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                                  child: Text(
                                    gameState.aiMessage,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 20,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  if (gameState.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        gameState.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),

                  // The waveform only while recording, so the student and its line get the room otherwise.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: isRecording
                        ? AudioVisualizer(currentDecibels: gameState.currentDecibels, isListening: true)
                        : const SizedBox(width: double.infinity),
                  ),
                  const SizedBox(height: 16),

                  // What the user said last
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: gameState.userTranscript.isNotEmpty ? 1.0 : 0.0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32.0),
                      child: Text(
                        '"${gameState.userTranscript}"',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Mic button
                  Semantics(
                    button: true,
                    label: isRecording ? 'Stop and submit' : 'Start recording',
                    child: GestureDetector(
                      onTap: isProcessing
                          ? null
                          : isGameOver
                          ? notifier.resetGame
                          : notifier.toggleRecording,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: buttonColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: buttonColor.withValues(alpha: 0.4), blurRadius: 20, spreadRadius: 2),
                          ],
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                              )
                            : Icon(
                                isGameOver
                                    ? Icons.refresh
                                    : isRecording
                                    ? Icons.stop
                                    : Icons.mic,
                                size: 32,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isGameOver
                        ? 'Tap to start a new session'
                        : isRecording
                        ? 'Tap to submit'
                        : isProcessing
                        ? (inSession ? 'Grading your answer...' : 'Preparing questions...')
                        : inSession
                        ? 'Tap to explain your answer'
                        : 'Tap to explain your topic',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  SizedBox(
                    height: 48,
                    child: gameState.status == GameStatus.awaitingAnswer
                        ? TextButton(
                            onPressed: notifier.skipQuestion,
                            child: const Text("I don't know - skip", style: TextStyle(color: Colors.white38)),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final String question;
  final int attemptsUsed;
  final int maxAttempts;

  const _QuestionCard({required this.question, required this.attemptsUsed, required this.maxAttempts});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('QUESTION', style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: Colors.white38)),
              const Spacer(),
              Text(
                attemptsUsed == 0 ? 'First try' : 'Try ${attemptsUsed + 1} of $maxAttempts',
                style: TextStyle(fontSize: 11, color: attemptsUsed == 0 ? Colors.white38 : Colors.orangeAccent),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(question, style: const TextStyle(fontSize: 15, height: 1.4, color: Colors.white)),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// The student sprite, with the points from the last answer floating above it.
class _Student extends ConsumerWidget {
  final double size;
  final StudentPose pose;
  final int points;

  const _Student({required this.size, required this.pose, required this.points});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: size * 1.6,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Semantics(
            label: 'Student, ${pose.name}',
            child: StudentSprite(
              pose: pose,
              skinId: ref.watch(profileProvider).activeSprite,
              theme: ref.watch(themeSpecProvider),
              size: size,
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: RankBadge(rank: ref.watch(profileProvider).rank, size: (size * 0.24).clamp(20.0, 36.0)),
          ),
          if (points > 0)
            Positioned(
              top: 0,
              right: 0,
              child: TweenAnimationBuilder<double>(
                key: ValueKey(Object.hash(points, pose)),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                builder: (context, t, child) => Opacity(
                  opacity: t < 0.8 ? 1 : (1 - t) * 5,
                  child: Transform.translate(offset: Offset(0, -24 * t), child: child),
                ),
                child: Text(
                  '+$points',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
