import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'services/backend_service.dart';
import 'services/settings_service.dart';
import 'sprites/sprite_catalog.dart';
import 'sprites/student_art.dart';
import 'state/game_state_notifier.dart';
import 'state/player_state.dart';
import 'theme/app_themes.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService().load();
  runApp(ProviderScope(overrides: [initialSettingsProvider.overrideWithValue(settings)], child: const DocentApp()));
}

class DocentApp extends ConsumerWidget {
  const DocentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Docent',
      debugShowCheckedModeBanner: false,
      theme: docentTheme(ref.watch(themeSpecProvider)),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends ConsumerStatefulWidget {
  const AuthWrapper({super.key});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String? _error;
  String _loadingMessage = 'Initializing Docent...';

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _loadingMessage = 'Waking up the server...';
    });

    final backend = ref.read(backendServiceProvider);
    await backend.loadToken();

    final wakeError = await backend.wakeUpServer();
    if (!mounted) return;
    if (wakeError != null) {
      setState(() => _error = wakeError);
      return;
    }

    try {
      final valid = await backend.validateToken();
      if (!mounted) return;
      setState(() {
        _isAuthenticated = valid;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoading) {
      return _isAuthenticated ? const MainNavigationScreen() : const AuthScreen();
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StudentSprite(
                pose: _error == null ? StudentPose.sleeping : StudentPose.lost,
                skinId: ref.watch(settingsProvider).spriteId,
                theme: ref.watch(themeSpecProvider),
                size: 160,
              ),
              const SizedBox(height: 24),
              Text(
                _error == null ? _loadingMessage : 'Offline: $_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w500),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(onPressed: _checkAuth, icon: const Icon(Icons.refresh), label: const Text('Retry')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
