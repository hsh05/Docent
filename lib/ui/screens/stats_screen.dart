import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/game_state.dart';
import '../../services/backend_service.dart';
import '../../state/game_state_notifier.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  bool _startingReview = false;

  Future<HistoryData> _refresh() {
    ref.invalidate(weaknessProvider);
    return ref.refresh(historyProvider.future);
  }

  Future<void> _startDailyReview() async {
    final messenger = ScaffoldMessenger.of(context);
    final game = ref.read(gameStateProvider);
    if (game.hasSession && game.status != GameStatus.gameOver) {
      messenger.showSnackBar(const SnackBar(content: Text('Finish or end your current session first.')));
      return;
    }

    setState(() => _startingReview = true);
    try {
      final review = await ref.read(backendServiceProvider).startDailyReview();
      if (!mounted) return;
      if (review == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text("You're all caught up! Nothing is due for review right now.")),
        );
      } else {
        ref.read(gameStateProvider.notifier).startReviewSession(review);
        ref.read(bottomNavProvider.notifier).state = 0;
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _startingReview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Progress'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              Text('Failed to load history: $err', textAlign: TextAlign.center),
              TextButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          ),
        ),
        data: (history) {
          final sessions = history.sessions;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(24),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _OverviewCard(sessions: sessions),
                          const SizedBox(height: 24),
                          _ReviewButton(
                            dueCount: history.dueReviews,
                            loading: _startingReview,
                            onPressed: _startDailyReview,
                          ),
                          const SizedBox(height: 24),
                          const _InsightCard(),
                          const SizedBox(height: 24),
                          if (sessions.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 24),
                              child: Center(child: Text('No study sessions yet. Start talking!')),
                            ),
                        ]),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _SessionTile(session: sessions[index]),
                          childCount: sessions.length,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final List<SessionHistoryItem> sessions;

  const _OverviewCard({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final graded = sessions.where((s) => s.answered > 0).toList();
    final totalQuestions = graded.fold<int>(0, (sum, s) => sum + s.answered);
    final totalPassed = graded.fold<int>(0, (sum, s) => sum + s.passed);
    final accuracy = totalQuestions == 0 ? 0.0 : totalPassed / totalQuestions * 100;
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, primary.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatColumn(label: 'Sessions', value: '${sessions.length}'),
          _StatColumn(label: 'Answered', value: '$totalQuestions'),
          _StatColumn(label: 'Accuracy', value: '${accuracy.toStringAsFixed(0)}%'),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8))),
      ],
    );
  }
}

class _ReviewButton extends StatelessWidget {
  final int dueCount;
  final bool loading;
  final VoidCallback onPressed;

  const _ReviewButton({required this.dueCount, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: loading ? null : onPressed,
      icon: loading
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.psychology, color: Colors.white),
      label: Text(
        dueCount > 0 ? 'Start Daily Review ($dueCount due)' : 'Daily Review',
        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: dueCount > 0
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _InsightCard extends ConsumerWidget {
  const _InsightCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secondary = Theme.of(context).colorScheme.secondary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: secondary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: secondary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: secondary, size: 20),
              const SizedBox(width: 8),
              const Text('AI Diagnostic Insight', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          ref
              .watch(weaknessProvider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const Text('Unable to run diagnostic clustering right now.'),
                data: (insight) => Text(insight, style: const TextStyle(fontSize: 14, height: 1.4)),
              ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final SessionHistoryItem session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final scoreColor = session.score >= 80
        ? Colors.greenAccent
        : session.score >= 50
        ? Colors.orangeAccent
        : Colors.redAccent;
    final unfinished = session.answered < session.total;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  value: session.score / 100,
                  backgroundColor: Colors.white.withValues(alpha: 0.05),
                  color: scoreColor,
                  strokeWidth: 4,
                ),
              ),
              Text('${session.score.toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(session.date, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5))),
                    if (session.isReview) const _Tag(text: 'REVIEW'),
                    if (unfinished) const _Tag(text: 'UNFINISHED'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  session.topicPreview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  '${session.passed}/${session.total} correct${session.points > 0 ? '  ·  +${session.points} pts' : ''}${_ratingText(session.ratingDelta)}',
                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;

  const _Tag({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: const TextStyle(fontSize: 10, letterSpacing: 0.8, color: Colors.white54)),
    );
  }
}

String _ratingText(int? delta) {
  if (delta == null || delta == 0) return '';
  return '  ·  ${delta > 0 ? '+' : ''}$delta rating';
}
