import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/time_entry.dart';
import '../../../utils/color_utils.dart';
import '../../../utils/time_utils.dart';

class TimeEntryBlock extends StatelessWidget {
  final TimeEntry entry;
  final double heightPerMinute;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTap;
  final void Function(DismissDirection)? onDismissed;
  final bool showSwipeHint;

  const TimeEntryBlock({
    super.key,
    required this.entry,
    required this.heightPerMinute,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
    this.onDismissed,
    this.showSwipeHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(entry.projectColor);
    final duration = entry.elapsed;
    final height = (duration.inMinutes * heightPerMinute).clamp(40.0, double.infinity);

    Widget content = Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: projectColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: projectColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          onDoubleTap: onDoubleTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Time range
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: projectColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${TimeUtils.formatTime(entry.start)} - ${entry.stop != null ? TimeUtils.formatTime(entry.stop!) : 'now'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: projectColor.darker(0.2),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      TimeUtils.formatDurationShort(duration),
                      style: TextStyle(
                        fontSize: 12,
                        color: projectColor.darker(0.1),
                      ),
                    ),
                  ],
                ),
                if (height > 60) ...[
                  const SizedBox(height: 8),
                  // Project name
                  Text(
                    entry.projectName ?? 'No Project',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary.withValues(alpha: 0.9),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (height > 80 && entry.description != null && entry.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  // Description
                  Text(
                    entry.description!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (entry.isRunning) ...[
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.timerActive,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Running',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.timerActive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (onDismissed != null) {
      content = Dismissible(
        key: Key('entry_${entry.id ?? entry.localId}'),
        direction: DismissDirection.endToStart,
        background: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Icon(
            Icons.delete_outline,
            color: AppColors.error,
          ),
        ),
        confirmDismiss: (direction) async {
          return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Delete Entry'),
              content: const Text('This will delete the entry and extend the previous entry to cover this time. Continue?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                ),
              ],
            ),
          ) ?? false;
        },
        onDismissed: onDismissed,
        child: content,
      );
    }

    return content;
  }
}

class CompactTimeEntryBlock extends StatelessWidget {
  final TimeEntry entry;
  final VoidCallback? onTap;

  const CompactTimeEntryBlock({
    super.key,
    required this.entry,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(entry.projectColor);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: projectColor, width: 3),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.projectName ?? 'No Project',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (entry.description != null && entry.description!.isNotEmpty)
                    Text(
                      entry.description!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${TimeUtils.formatTime(entry.start)} - ${entry.stop != null ? TimeUtils.formatTime(entry.stop!) : 'now'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  TimeUtils.formatDurationShort(entry.elapsed),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
