import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/time_entry.dart';
import '../../../utils/time_utils.dart';
import '../../providers/time_entries_provider.dart';
import 'time_entry_block.dart';
import 'time_entry_edit_mask.dart';
import 'time_entry_detail_popup.dart';
import 'draggable_time_handle.dart';

class DayTimeline extends ConsumerStatefulWidget {
  final DateTime date;
  final List<TimeEntry> entries;

  const DayTimeline({
    super.key,
    required this.date,
    required this.entries,
  });

  @override
  ConsumerState<DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends ConsumerState<DayTimeline> {
  static const double _heightPerMinute = 1.5;
  static const double _hourHeight = _heightPerMinute * 60;
  TimeEntry? _editingEntry;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentTime();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToCurrentTime() {
    final now = DateTime.now();
    if (TimeUtils.isSameDay(widget.date, now)) {
      final offset = (now.hour * _hourHeight) - 100;
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          offset.clamp(0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _onEntryTap(TimeEntry entry) {
    setState(() {
      _editingEntry = entry;
    });
  }

  void _onEntryLongPress(TimeEntry entry) {
    showTimeEntryDetailPopup(context, entry);
  }

  void _onEntryDoubleTap(TimeEntry entry) {
    if (entry.id == null) return;
    ref.read(timeEntriesProvider.notifier).splitEntry(entry.id!);
  }

  void _onEntryDismissed(TimeEntry entry, int index) {
    if (entry.id == null || index == 0) return;

    // Find the previous entry
    final previousEntry = widget.entries[index - 1];
    if (previousEntry.id == null) return;

    ref.read(timeEntriesProvider.notifier).deleteAndExtendPrevious(
          entryId: entry.id!,
          previousEntryId: previousEntry.id!,
        );
  }

  void _onBoundaryChanged(int firstIndex, int secondIndex, DateTime newTime) {
    final firstEntry = widget.entries[firstIndex];
    final secondEntry = widget.entries[secondIndex];

    if (firstEntry.id == null || secondEntry.id == null) return;

    ref.read(timeEntriesProvider.notifier).adjustBoundary(
          firstEntryId: firstEntry.id!,
          secondEntryId: secondEntry.id!,
          newBoundary: newTime,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Timeline
        SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Stack(
            children: [
              // Hour lines and labels
              _HourLinesBackground(hourHeight: _hourHeight),

              // Current time indicator
              if (TimeUtils.isSameDay(widget.date, DateTime.now()))
                _CurrentTimeIndicator(hourHeight: _hourHeight),

              // Time entries
              Padding(
                padding: const EdgeInsets.only(left: 60),
                child: Column(
                  children: _buildTimelineItems(),
                ),
              ),
            ],
          ),
        ),

        // Edit mask overlay
        if (_editingEntry != null)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: TimeEntryEditMask(
              entry: _editingEntry!,
              onClose: () => setState(() => _editingEntry = null),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildTimelineItems() {
    if (widget.entries.isEmpty) {
      return [
        SizedBox(
          height: 24 * _hourHeight,
          child: const Center(
            child: Text(
              'No time entries',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
      ];
    }

    final items = <Widget>[];
    final startOfDay = DateTime(widget.date.year, widget.date.month, widget.date.day);

    for (var i = 0; i < widget.entries.length; i++) {
      final entry = widget.entries[i];

      // Calculate position from start of day
      final startMinutes = entry.start.difference(startOfDay).inMinutes;
      final topOffset = startMinutes * _heightPerMinute;

      // Add gap before first entry if needed
      if (i == 0 && startMinutes > 0) {
        items.add(SizedBox(height: topOffset));
      }

      // Add time entry block
      items.add(
        TimeEntryBlock(
          entry: entry,
          heightPerMinute: _heightPerMinute,
          onTap: () => _onEntryTap(entry),
          onLongPress: () => _onEntryLongPress(entry),
          onDoubleTap: () => _onEntryDoubleTap(entry),
          onDismissed: i > 0 ? (_) => _onEntryDismissed(entry, i) : null,
        ),
      );

      // Add draggable handle between entries
      if (i < widget.entries.length - 1) {
        final nextEntry = widget.entries[i + 1];
        final boundaryTime = entry.stop ?? DateTime.now();

        items.add(
          DraggableTimeHandle(
            time: boundaryTime,
            heightPerMinute: _heightPerMinute,
            minTime: entry.start.add(const Duration(minutes: 5)),
            maxTime: nextEntry.stop?.subtract(const Duration(minutes: 5)) ?? DateTime.now(),
            onTimeChanged: (newTime) => _onBoundaryChanged(i, i + 1, newTime),
          ),
        );
      }
    }

    // Fill remaining space
    final lastEntry = widget.entries.last;
    final lastEndMinutes = (lastEntry.stop ?? DateTime.now()).difference(startOfDay).inMinutes;
    final remainingMinutes = (24 * 60) - lastEndMinutes;
    if (remainingMinutes > 0) {
      items.add(SizedBox(height: remainingMinutes * _heightPerMinute));
    }

    return items;
  }
}

class _HourLinesBackground extends StatelessWidget {
  final double hourHeight;

  const _HourLinesBackground({required this.hourHeight});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24 * hourHeight,
      child: Column(
        children: List.generate(24, (hour) {
          return SizedBox(
            height: hourHeight,
            child: Row(
              children: [
                SizedBox(
                  width: 50,
                  child: Text(
                    '${hour.toString().padLeft(2, '0')}:00',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 1,
                    color: AppColors.shadowDark.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _CurrentTimeIndicator extends StatelessWidget {
  final double hourHeight;

  const _CurrentTimeIndicator({required this.hourHeight});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final minutesSinceMidnight = now.hour * 60 + now.minute;
    final topOffset = minutesSinceMidnight * (hourHeight / 60);

    return Positioned(
      top: topOffset,
      left: 0,
      right: 0,
      child: Row(
        children: [
          const SizedBox(width: 45),
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Container(
              height: 2,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
