import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Preferences kept on this device: theme, sound, and the last sprite worn
/// (so the student shows before the server answers).
class AppSettings {
  final String themeId;
  final bool muted;
  final String spriteId;

  const AppSettings({this.themeId = 'purple', this.muted = false, this.spriteId = 'student'});

  AppSettings copyWith({String? themeId, bool? muted, String? spriteId}) =>
      AppSettings(themeId: themeId ?? this.themeId, muted: muted ?? this.muted, spriteId: spriteId ?? this.spriteId);
}

class SettingsService {
  static const _themeKey = 'theme';
  static const _mutedKey = 'muted';
  static const _spriteKey = 'sprite';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<AppSettings> load() async {
    try {
      final values = await _storage.readAll();
      return AppSettings(
        themeId: values[_themeKey] ?? 'purple',
        muted: values[_mutedKey] == 'true',
        spriteId: values[_spriteKey] ?? 'student',
      );
    } catch (e) {
      debugPrint('Could not read settings: $e');
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    try {
      await _storage.write(key: _themeKey, value: settings.themeId);
      await _storage.write(key: _mutedKey, value: '${settings.muted}');
      await _storage.write(key: _spriteKey, value: settings.spriteId);
    } catch (e) {
      debugPrint('Could not save settings: $e');
    }
  }
}
