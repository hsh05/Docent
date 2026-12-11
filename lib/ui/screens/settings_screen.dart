import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sprites/sprite_catalog.dart';
import '../../sprites/student_art.dart';
import '../../state/game_state_notifier.dart';
import '../../state/player_state.dart';
import '../../theme/app_themes.dart';
import 'auth_screen.dart';

Future<void> signOut(BuildContext context, WidgetRef ref) async {
  await ref.read(backendServiceProvider).logout();
  resetUserState(ref);
  if (context.mounted) {
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final sprite = ref.watch(profileProvider).activeSprite;
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('Theme'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82,
            children: [
              for (final theme in AppThemes.all)
                _ThemeTile(
                  theme: theme,
                  spriteId: sprite,
                  selected: theme.id == settings.themeId,
                  onTap: () => notifier.setTheme(theme.id),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Sound'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound effects'),
            subtitle: const Text('Chimes for right and wrong answers, and the shop'),
            value: !settings.muted,
            onChanged: (on) => notifier.setMuted(!on),
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Account'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => signOut(context, ref),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1.2, color: Colors.white54)),
  );
}

class _ThemeTile extends StatelessWidget {
  final AppThemeSpec theme;
  final String spriteId;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeTile({required this.theme, required this.spriteId, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${theme.name} theme',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? theme.primary : theme.border, width: selected ? 3 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StudentSprite(pose: StudentPose.idle, skinId: spriteId, theme: theme, size: 64, still: !selected),
              const SizedBox(height: 6),
              Text(theme.name, style: TextStyle(color: selected ? theme.primary : Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
