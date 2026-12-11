import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/player.dart';
import '../../sprites/rank_badge.dart';
import '../../sprites/sprite_catalog.dart';
import '../../sprites/student_art.dart';
import '../../state/player_state.dart';

/// Full-screen moment shown over the results when a session earns a new rank.
class RankUpScreen extends ConsumerWidget {
  final RatingChange change;

  const RankUpScreen({super.key, required this.change});

  static Route<void> route(RatingChange change) => PageRouteBuilder(
    opaque: false,
    fullscreenDialog: true,
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => RankUpScreen(change: change),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rank = change.rankAfter;
    final color = rankColor(rank.tier);
    final theme = ref.watch(themeSpecProvider);
    final newTier = rank.tier != change.rankBefore.tier;

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.88),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  newTier ? 'NEW RANK' : 'RANK UP',
                  style: TextStyle(color: color, letterSpacing: 4, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.3, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) => Transform.scale(scale: t, child: child),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 60, spreadRadius: 8)],
                    ),
                    child: RankBadge(rank: rank, size: 120),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  rank.name,
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 8),
                DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white60),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(change.rankBefore.name),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward, size: 16, color: Colors.white60),
                      ),
                      Text('${rank.name}   ·   ${change.after} rating'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                StudentSprite(
                  pose: StudentPose.won,
                  skinId: ref.watch(profileProvider).activeSprite,
                  theme: theme,
                  size: 128,
                ),
                for (final id in change.unlockedSprites) ...[
                  const SizedBox(height: 20),
                  _Unlocked(skin: skinById(id), color: color),
                ],
                const SizedBox(height: 32),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Unlocked extends ConsumerWidget {
  final SpriteSkin skin;
  final Color color;

  const _Unlocked({required this.skin, required this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
    decoration: BoxDecoration(
      border: Border.all(color: color.withValues(alpha: 0.6)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StudentSprite(pose: StudentPose.correct, skinId: skin.id, theme: ref.watch(themeSpecProvider), size: 56),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unlocked: ${skin.name}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const Text('Wear it from the Student tab', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ],
    ),
  );
}
