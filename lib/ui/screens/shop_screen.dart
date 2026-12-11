import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/player.dart';
import '../../services/backend_service.dart';
import '../../services/sfx_service.dart';
import '../../sprites/rank_badge.dart';
import '../../sprites/sprite_catalog.dart';
import '../../sprites/student_art.dart';
import '../../state/game_state_notifier.dart';
import '../../state/player_state.dart';
import '../../theme/app_themes.dart';

/// The "Student" tab: points, streak, and the sprite shop.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  String? _busyId;

  Future<void> _refresh() async {
    await ref.read(profileProvider.notifier).refresh();
    ref.invalidate(shopProvider);
    await ref.read(shopProvider.future);
  }

  Future<void> _act(ShopItem item, SpriteSkin skin) async {
    final profile = ref.read(profileProvider);
    if (item.owned && profile.activeSprite == item.id) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!item.owned && item.rank != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Reach ${_tierName(item.rank!)} rank to unlock ${skin.name}. Ranked rating rises with strong sessions.',
          ),
        ),
      );
      return;
    }

    if (!item.owned) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Unlock ${skin.name}?'),
          content: Text('This spends ${item.price} of your ${profile.points} points.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Unlock')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _busyId = item.id);
    try {
      final backend = ref.read(backendServiceProvider);
      final updated = item.owned ? await backend.equipSprite(item.id) : await backend.buySprite(item.id);
      ref.read(profileProvider.notifier).update(updated);
      ref.invalidate(shopProvider);
      if (!item.owned) {
        ref.read(sfxServiceProvider).play(Sfx.buy);
        messenger.showSnackBar(SnackBar(content: Text('${skin.name} unlocked and equipped!')));
      }
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final theme = ref.watch(themeSpecProvider);
    final shop = ref.watch(shopProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your Student'), backgroundColor: Colors.transparent, elevation: 0),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            _ProfileCard(profile: profile),
            const SizedBox(height: 12),
            _RankCard(profile: profile),
            const SizedBox(height: 20),
            Text(
              'Earn points by explaining well: strong first answers and streaks earn the most.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            shop.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  e is ApiException ? e.message : 'Could not load the shop. Pull to retry.',
                  textAlign: TextAlign.center,
                ),
              ),
              data: (items) => GridView.count(
                crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
                children: [
                  for (final item in items)
                    _ShopTile(
                      item: item,
                      skin: skinById(item.id),
                      equipped: profile.activeSprite == item.id,
                      affordable: item.price != null && profile.points >= item.price!,
                      busy: _busyId == item.id,
                      theme: theme,
                      onTap: _busyId == null ? () => _act(item, skinById(item.id)) : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  final PlayerProfile profile;

  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          StudentSprite(
            pose: profile.streak >= 3 ? StudentPose.streak : StudentPose.idle,
            skinId: profile.activeSprite,
            theme: ref.watch(themeSpecProvider),
            size: 96,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stars, color: Colors.amberAccent),
                    const SizedBox(width: 6),
                    Text(
                      '${profile.points}',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(width: 6),
                    const Text('points', style: TextStyle(color: Colors.white54)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      size: 18,
                      color: profile.streak > 0 ? Colors.deepOrangeAccent : Colors.white38,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        profile.streak > 0
                            ? '${profile.streak} first-try answers in a row'
                            : 'Nail a question first try to start a streak',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.lifetimePoints} earned in total',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopTile extends StatelessWidget {
  final ShopItem item;
  final SpriteSkin skin;
  final bool equipped;
  final bool affordable;
  final bool busy;
  final AppThemeSpec theme;
  final VoidCallback? onTap;

  const _ShopTile({
    required this.item,
    required this.skin,
    required this.equipped,
    required this.affordable,
    required this.busy,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final locked = !item.owned;

    final Widget label;
    if (busy) {
      label = const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2));
    } else if (equipped) {
      label = Text(
        'Equipped',
        style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
      );
    } else if (item.owned) {
      label = const Text('Wear', style: TextStyle(color: Colors.white70));
    } else if (item.rank != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock, size: 14, color: rankColor(item.rank!)),
          const SizedBox(width: 4),
          Text(
            _tierName(item.rank!),
            style: TextStyle(fontWeight: FontWeight.bold, color: rankColor(item.rank!)),
          ),
        ],
      );
    } else {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.stars, size: 16, color: affordable ? Colors.amberAccent : Colors.white38),
          const SizedBox(width: 4),
          Text(
            '${item.price}',
            style: TextStyle(fontWeight: FontWeight.bold, color: affordable ? Colors.amberAccent : Colors.white38),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      selected: equipped,
      label:
          '${skin.name}, ${equipped
              ? 'equipped'
              : item.owned
              ? 'owned'
              : item.rank != null
              ? 'unlocks at ${_tierName(item.rank!)} rank'
              : '${item.price} points'}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: equipped ? colors.primary : colors.outlineVariant, width: equipped ? 2 : 1),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: Opacity(
                  opacity: locked && !affordable ? 0.45 : 1,
                  child: FittedBox(
                    child: StudentSprite(
                      pose: equipped ? StudentPose.correct : StudentPose.idle,
                      skinId: skin.id,
                      theme: theme,
                      size: 96,
                      still: !equipped,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                skin.name,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              Text(
                item.rank != null ? 'Rank reward' : (skin.kind == SpriteKind.character ? 'Character' : 'Outfit'),
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
              const SizedBox(height: 6),
              label,
            ],
          ),
        ),
      ),
    );
  }
}

String _tierName(String tier) => '${tier[0].toUpperCase()}${tier.substring(1)}';

/// Ranked rating: the current rank and the way to the next division.
class _RankCard extends StatelessWidget {
  final PlayerProfile profile;

  const _RankCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rank = profile.rank;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: rankColor(rank.tier).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RankProgress(rank: rank, rating: profile.rating),
          const SizedBox(height: 10),
          Text(
            rank.nextAt == null
                ? 'Top of the ladder. Keep teaching well to stay here.'
                : '${rank.nextAt! - profile.rating} rating to the next rank. Strong study sessions raise it; weak ones lower it.',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
