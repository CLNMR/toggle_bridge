import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../providers/timer_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/timer/current_timer_display.dart';
import '../widgets/timer/project_quick_buttons.dart';
import '../widgets/timer/start_timer_dialog.dart';
import '../widgets/neumorphic/neu_button.dart';

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(timerProvider);
    final authState = ref.watch(authStateProvider);
    final isRunning = timerState.isRunning;

    if (!authState.isAuthenticated) {
      return const _NotConnectedView();
    }

    return SafeArea(
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Timer',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (timerState.isLoading)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  ),
              ],
            ),
          ),

          // Current timer display
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: CurrentTimerDisplay(),
          ),

          const SizedBox(height: 32),

          // Section title for quick projects
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(
                  Icons.star,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Quick Start',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                if (isRunning)
                  Text(
                    'Tap to switch',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Quick project buttons
          const Expanded(
            child: SingleChildScrollView(
              child: ProjectQuickButtons(),
            ),
          ),

          // Error message
          if (timerState.error != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      timerState.error!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Main action button
          Padding(
            padding: const EdgeInsets.all(20),
            child: _MainActionButton(
              isRunning: isRunning,
              onStartPressed: () => showStartTimerDialog(context),
              onStopPressed: () {
                ref.read(timerProvider.notifier).stopTimer();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MainActionButton extends StatelessWidget {
  final bool isRunning;
  final VoidCallback onStartPressed;
  final VoidCallback onStopPressed;

  const _MainActionButton({
    required this.isRunning,
    required this.onStartPressed,
    required this.onStopPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: NeuButton(
        onPressed: isRunning ? onStopPressed : onStartPressed,
        padding: const EdgeInsets.symmetric(vertical: 20),
        color: isRunning ? AppColors.error : AppColors.accent,
        borderRadius: BorderRadius.circular(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isRunning ? Icons.stop : Icons.play_arrow,
              color: Colors.white,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              isRunning ? 'Stop Timer' : 'Start Timer',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotConnectedView extends StatelessWidget {
  const _NotConnectedView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.link_off,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 24),
            const Text(
              'Not Connected',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Connect your Toggl account in Settings to start tracking time',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            NeuButton(
              onPressed: () {
                // Navigate to settings tab
                DefaultTabController.of(context).animateTo(2);
              },
              color: AppColors.accent,
              child: const Text(
                'Go to Settings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
