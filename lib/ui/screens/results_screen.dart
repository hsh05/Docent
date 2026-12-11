import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/game_state.dart';
import '../../models/player.dart';
import '../../sprites/rank_badge.dart';
import '../../sprites/sprite_catalog.dart';
import '../../sprites/student_art.dart';
import '../../state/game_state_notifier.dart';
import '../../state/player_state.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  static const passMark = GameState.passMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateProvider);
    final percentage = gameState.currentPercentage;
    final isWin = percentage >= passMark;
    final missed = gameState.questions.length - gameState.correctCount;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(gameState.isReview ? 'Review Results' : 'Session Results'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: (isWin ? Colors.green : Colors.redAccent).withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        StudentSprite(
                          pose: isWin ? StudentPose.won : StudentPose.lost,
                          skinId: ref.watch(profileProvider).activeSprite,
                          theme: ref.watch(themeSpecProvider),
                          size: 112,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${percentage.toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isWin ? 'Passed! Great teaching.' : 'Needs review',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(color: isWin ? Colors.greenAccent : Colors.redAccent),
                        ),
                        const SizedBox(height: 12),
                        _PointsBadge(points: gameState.sessionPoints, balance: ref.watch(profileProvider).points),
                        if (gameState.ratingChange != null) ...[
                          const SizedBox(height: 8),
                          _RatingBadge(change: gameState.ratingChange!),
                        ],
                        if (missed > 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            '$missed question${missed == 1 ? '' : 's'} added to your daily review.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white54),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Question Breakdown',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: gameState.questions.length,
                      itemBuilder: (context, index) {
                        final question = gameState.questions[index];
                        final outcome = gameState.outcomes[question.id];
                        final passed = outcome?.passed ?? false;
                        final note = outcome == null
                            ? 'Not answered'
                            : outcome.skipped
                            ? 'Skipped'
                            : passed
                            ? (outcome.attempts > 1 ? 'Got it on the follow-up' : 'Nailed it first try')
                            : outcome.feedback;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                passed ? Icons.check_circle : Icons.cancel,
                                color: passed ? Colors.greenAccent : Colors.redAccent,
                                size: 24,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(question.text, style: const TextStyle(color: Colors.white, height: 1.4)),
                                    if (note.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(note, style: const TextStyle(color: Colors.white54, fontSize: 13)),
                                    ],
                                  ],
                                ),
                              ),
                              if (outcome != null) ...[
                                const SizedBox(width: 12),
                                Text(
                                  '+${outcome.points}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: outcome.points > 0 ? Colors.amberAccent : Colors.white38,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      ref.read(gameStateProvider.notifier).resetGame();
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text(
                      'Start New Session',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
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

class _PointsBadge extends StatelessWidget {
  final int points;
  final int balance;

  const _PointsBadge({required this.points, required this.balance});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars, color: Colors.amberAccent, size: 20),
          const SizedBox(width: 6),
          Text(
            '+$points points  ·  $balance to spend',
            style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// How the session moved the ranked rating.
class _RatingBadge extends StatelessWidget {
  final RatingChange change;

  const _RatingBadge({required this.change});

  @override
  Widget build(BuildContext context) {
    final up = change.delta >= 0;
    final color = rankColor(change.rankAfter.tier);
    final String note;
    if (change.rankedUp) {
      note = 'promoted to ${change.rankAfter.name}!';
    } else if (change.rankedDown) {
      note = 'down to ${change.rankAfter.name}';
    } else {
      note = change.rankAfter.name;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RankBadge(rank: change.rankAfter, size: 24),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${up ? '+' : ''}${change.delta} rating  ·  $note',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
