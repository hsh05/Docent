import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'services/backend_service.dart';
import 'state/game_state_notifier.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/main_navigation_screen.dart';

void main() {
  runApp(const ProviderScope(child: DocentApp()));
}

ThemeData docentTheme() => ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0F0C1B),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF7C4DFF),
        secondary: Color(0xFF3E00FF),
        surface: Color(0xFF1A1628),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Color(0xFFE2E1E6)),
        bodyMedium: TextStyle(color: Color(0xFFA5A2B0)),
      ),
    );

class DocentApp extends StatelessWidget {
  const DocentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Docent',
      debugShowCheckedModeBanner: false,
      theme: docentTheme(),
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
              if (_error == null)
                const CircularProgressIndicator(color: Color(0xFF7C4DFF))
              else
                const Icon(Icons.cloud_off, size: 48, color: Colors.white54),
              const SizedBox(height: 24),
              Text(
                _error == null ? _loadingMessage : 'Offline: $_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w500),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _checkAuth,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
