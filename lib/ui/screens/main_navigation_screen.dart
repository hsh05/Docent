import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'home_screen.dart';
import 'shop_screen.dart';
import 'stats_screen.dart';
import '../../state/game_state_notifier.dart';
import '../../state/player_state.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(profileProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    // Read the current tab index
    final currentIndex = ref.watch(bottomNavProvider);

    // The screens that correspond to our tabs
    const screens = [HomeScreen(), ShopScreen(), StatsScreen()];

    return Scaffold(
      // IndexedStack preserves the state of the screens when switching tabs
      body: IndexedStack(index: currentIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, -2)),
          ],
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) {
            // Update the Riverpod state when a tab is tapped
            ref.read(bottomNavProvider.notifier).state = index;
          },
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
          indicatorColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.mic_none), selectedIcon: Icon(Icons.mic), label: 'Study'),
            NavigationDestination(icon: Icon(Icons.face_outlined), selectedIcon: Icon(Icons.face), label: 'Student'),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Progress',
            ),
          ],
        ),
      ),
    );
  }
}
