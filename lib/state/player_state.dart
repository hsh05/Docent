import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/player.dart';
import '../services/settings_service.dart';
import '../services/sfx_service.dart';
import '../theme/app_themes.dart';
import 'game_state_notifier.dart';

final settingsServiceProvider = Provider<SettingsService>((ref) => SettingsService());

/// The settings read at startup (main() overrides this).
final initialSettingsProvider = Provider<AppSettings>((ref) => const AppSettings());

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  void _update(AppSettings next) {
    state = next;
    ref.read(settingsServiceProvider).save(next);
  }

  void setTheme(String id) => _update(state.copyWith(themeId: id));
  void setMuted(bool muted) => _update(state.copyWith(muted: muted));
  void rememberSprite(String id) {
    if (id != state.spriteId) _update(state.copyWith(spriteId: id));
  }
}

final themeSpecProvider = Provider<AppThemeSpec>((ref) => AppThemes.byId(ref.watch(settingsProvider).themeId));

final sfxServiceProvider = Provider<SfxService>((ref) {
  final service = SfxService();
  ref.onDispose(service.dispose);
  ref.listen(settingsProvider.select((s) => s.muted), (_, muted) => service.muted = muted, fireImmediately: true);
  return service;
});

final profileProvider = NotifierProvider<ProfileNotifier, PlayerProfile>(ProfileNotifier.new);

class ProfileNotifier extends Notifier<PlayerProfile> {
  @override
  PlayerProfile build() => PlayerProfile(activeSprite: ref.read(settingsProvider).spriteId);

  Future<void> refresh() async {
    try {
      update(await ref.read(backendServiceProvider).getProfile());
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }
  }

  void update(PlayerProfile profile) {
    state = profile;
    ref.read(settingsProvider.notifier).rememberSprite(profile.activeSprite);
  }
}

final shopProvider = FutureProvider<List<ShopItem>>((ref) => ref.read(backendServiceProvider).getShop());
