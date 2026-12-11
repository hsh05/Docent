import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/game_state_notifier.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  static const passMark = 60.0;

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
                        Text(
                          '${percentage.toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isWin ? 'Passed! Great teaching.' : 'Needs review',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: isWin ? Colors.greenAccent : Colors.redAccent),
                        ),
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
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold, color: Colors.white70),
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
                            color: const Color(0xFF1A1628),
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
