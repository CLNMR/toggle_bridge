import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/time_utils.dart';
import '../../../utils/color_utils.dart';
import '../../providers/timer_provider.dart';
import '../neumorphic/neu_container.dart';

class CurrentTimerDisplay extends ConsumerWidget {
  const CurrentTimerDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(timerProvider);
    final isRunning = timerState.isRunning;
    final entry = timerState.currentEntry;

    return NeuContainer(
      padding: const EdgeInsets.all(32),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Timer display
          _TimerDigits(
            duration: timerState.elapsed,
            isRunning: isRunning,
          ),

          const SizedBox(height: 16),

          // Start time
          if (entry != null) ...[
            Text(
              'Started at ${TimeUtils.formatTime(entry.start)}',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Project info
          if (entry != null && entry.projectId != null)
            _ProjectInfo(
              projectName: entry.projectName ?? 'Unknown Project',
              clientName: entry.clientName,
              color: entry.projectColor,
            )
          else if (!isRunning)
            const Text(
              'No timer running',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimerDigits extends StatelessWidget {
  final Duration duration;
  final bool isRunning;

  const _TimerDigits({
    required this.duration,
    required this.isRunning,
  });

  @override
  Widget build(BuildContext context) {
    final timeString = TimeUtils.formatDuration(duration);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Pulsing indicator when running
        if (isRunning) ...[
          _PulsingDot(),
          const SizedBox(width: 16),
        ],
        Text(
          timeString,
          style: TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.bold,
            color: isRunning ? AppColors.timerActive : AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
            letterSpacing: 2,
          ),
        ),
        if (isRunning) const SizedBox(width: 32),
      ],
    );
  }
}

class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.timerActive.withValues(alpha: _animation.value),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.timerActive.withValues(alpha: _animation.value * 0.5),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProjectInfo extends StatelessWidget {
  final String projectName;
  final String? clientName;
  final String? color;

  const _ProjectInfo({
    required this.projectName,
    this.clientName,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(color);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: projectColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                projectName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (clientName != null && clientName!.isNotEmpty)
                Text(
                  clientName!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
