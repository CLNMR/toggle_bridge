import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../utils/time_utils.dart';
import '../providers/time_entries_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/calendar/day_timeline.dart';
import '../widgets/neumorphic/neu_button.dart';
import '../widgets/neumorphic/neu_container.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesState = ref.watch(timeEntriesProvider);
    final authState = ref.watch(authStateProvider);

    if (!authState.isAuthenticated) {
      return const _NotConnectedView();
    }

    return SafeArea(
      child: Column(
        children: [
          // Header with date navigation
          _DateNavigationHeader(
            date: entriesState.selectedDate,
            onPreviousDay: () {
              ref.read(timeEntriesProvider.notifier).goToPreviousDay();
            },
            onNextDay: () {
              ref.read(timeEntriesProvider.notifier).goToNextDay();
            },
            onToday: () {
              ref.read(timeEntriesProvider.notifier).goToToday();
            },
            onDatePick: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: entriesState.selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (date != null) {
                ref.read(timeEntriesProvider.notifier).selectDate(date);
              }
            },
          ),

          // Summary bar
          _DaySummaryBar(
            totalDuration: entriesState.totalDuration,
            entryCount: entriesState.entries.length,
            isLoading: entriesState.isLoading,
          ),

          // Error message
          if (entriesState.error != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      entriesState.error!,
                      style: const TextStyle(fontSize: 12, color: AppColors.error),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 20),
                    color: AppColors.error,
                    onPressed: () {
                      ref.read(timeEntriesProvider.notifier).refresh();
                    },
                  ),
                ],
              ),
            ),

          // Timeline
          Expanded(
            child: entriesState.isLoading && entriesState.entries.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      await ref.read(timeEntriesProvider.notifier).refresh();
                    },
                    color: AppColors.accent,
                    child: DayTimeline(
                      date: entriesState.selectedDate,
                      entries: entriesState.entries,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DateNavigationHeader extends StatelessWidget {
  final DateTime date;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onToday;
  final VoidCallback onDatePick;

  const _DateNavigationHeader({
    required this.date,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onToday,
    required this.onDatePick,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = TimeUtils.isSameDay(date, DateTime.now());

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Previous day button
          NeuButton(
            onPressed: onPreviousDay,
            padding: const EdgeInsets.all(12),
            borderRadius: BorderRadius.circular(12),
            child: const Icon(
              Icons.chevron_left,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(width: 12),

          // Date display
          Expanded(
            child: GestureDetector(
              onTap: onDatePick,
              child: NeuContainer(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    Text(
                      TimeUtils.formatRelativeDate(date),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (!isToday)
                      Text(
                        TimeUtils.formatDate(date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Next day button
          NeuButton(
            onPressed: onNextDay,
            padding: const EdgeInsets.all(12),
            borderRadius: BorderRadius.circular(12),
            isEnabled: !isToday,
            child: Icon(
              Icons.chevron_right,
              color: isToday ? AppColors.textMuted : AppColors.textPrimary,
            ),
          ),

          // Today button
          if (!isToday) ...[
            const SizedBox(width: 8),
            NeuButton(
              onPressed: onToday,
              padding: const EdgeInsets.all(12),
              borderRadius: BorderRadius.circular(12),
              child: const Icon(
                Icons.today,
                color: AppColors.accent,
                size: 22,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DaySummaryBar extends StatelessWidget {
  final Duration totalDuration;
  final int entryCount;
  final bool isLoading;

  const _DaySummaryBar({
    required this.totalDuration,
    required this.entryCount,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.access_time,
                size: 18,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Text(
                'Total: ${TimeUtils.formatDurationShort(totalDuration)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                '$entryCount ${entryCount == 1 ? 'entry' : 'entries'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (isLoading) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ],
          ),
        ],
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
              Icons.calendar_today_outlined,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 24),
            const Text(
              'Calendar',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Connect your Toggl account to view your time entries',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
