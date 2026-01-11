import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_colors.dart';
import 'core/theme/neumorphic_theme.dart';
import 'presentation/screens/timer_screen.dart';
import 'presentation/screens/calendar_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/widgets/settings/api_status_display.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/projects_provider.dart';
import 'presentation/providers/timer_provider.dart';
import 'presentation/providers/time_entries_provider.dart';

class ToggleBridgeApp extends ConsumerWidget {
  const ToggleBridgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Toggle Bridge',
      theme: NeuTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Initialize data when authenticated
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  void _initializeData() {
    final authState = ref.read(authStateProvider);
    if (authState.isAuthenticated) {
      // Refresh data
      ref.read(projectsProvider.notifier).refresh();
      ref.read(timerProvider.notifier).refresh();
      ref.read(timeEntriesProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch auth state to refresh when logged in
    ref.listen(authStateProvider, (previous, next) {
      if (previous?.isAuthenticated != next.isAuthenticated && next.isAuthenticated) {
        _initializeData();
      }
    });

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Offline banner
            const OfflineBanner(),

            // Main content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  TimerScreen(),
                  CalendarScreen(),
                  SettingsScreen(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BottomNavBar(
          tabController: _tabController,
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final TabController tabController;

  const _BottomNavBar({required this.tabController});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDark.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: TabBar(
            controller: tabController,
            indicatorSize: TabBarIndicatorSize.label,
            indicatorColor: Colors.transparent,
            dividerColor: Colors.transparent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textMuted,
            tabs: [
              _NavTab(
                icon: Icons.timer_outlined,
                activeIcon: Icons.timer,
                label: 'Timer',
                isActive: tabController.index == 0,
              ),
              _NavTab(
                icon: Icons.calendar_today_outlined,
                activeIcon: Icons.calendar_today,
                label: 'Calendar',
                isActive: tabController.index == 1,
              ),
              _NavTab(
                icon: Icons.settings_outlined,
                activeIcon: Icons.settings,
                label: 'Settings',
                isActive: tabController.index == 2,
              ),
            ],
            onTap: (index) {
              tabController.animateTo(index);
            },
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;

  const _NavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? activeIcon : icon,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
