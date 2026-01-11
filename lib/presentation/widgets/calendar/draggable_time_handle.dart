import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/time_utils.dart';

class DraggableTimeHandle extends StatefulWidget {
  final DateTime time;
  final void Function(DateTime newTime) onTimeChanged;
  final VoidCallback? onTap;
  final double heightPerMinute;
  final DateTime minTime;
  final DateTime maxTime;

  const DraggableTimeHandle({
    super.key,
    required this.time,
    required this.onTimeChanged,
    this.onTap,
    required this.heightPerMinute,
    required this.minTime,
    required this.maxTime,
  });

  @override
  State<DraggableTimeHandle> createState() => _DraggableTimeHandleState();
}

class _DraggableTimeHandleState extends State<DraggableTimeHandle> {
  bool _isDragging = false;
  double _dragOffset = 0;

  void _handleDragStart(DragStartDetails details) {
    setState(() {
      _isDragging = true;
      _dragOffset = 0;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset += details.delta.dy;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    // Calculate new time based on drag offset
    final minutesDelta = (_dragOffset / widget.heightPerMinute).round();
    final newTime = widget.time.add(Duration(minutes: minutesDelta));

    // Round to nearest 5 minutes
    final roundedTime = TimeUtils.roundTo5Minutes(newTime);

    // Clamp to min/max bounds
    DateTime clampedTime = roundedTime;
    if (clampedTime.isBefore(widget.minTime)) {
      clampedTime = widget.minTime;
    } else if (clampedTime.isAfter(widget.maxTime)) {
      clampedTime = widget.maxTime;
    }

    widget.onTimeChanged(clampedTime);

    setState(() {
      _isDragging = false;
      _dragOffset = 0;
    });
  }

  Future<void> _showTimePicker() async {
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(widget.time),
    );

    if (result != null) {
      final newTime = DateTime(
        widget.time.year,
        widget.time.month,
        widget.time.day,
        result.hour,
        result.minute,
      );

      // Clamp to bounds
      DateTime clampedTime = newTime;
      if (clampedTime.isBefore(widget.minTime)) {
        clampedTime = widget.minTime;
      } else if (clampedTime.isAfter(widget.maxTime)) {
        clampedTime = widget.maxTime;
      }

      widget.onTimeChanged(clampedTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, _dragOffset),
      child: GestureDetector(
        onTap: widget.onTap ?? _showTimePicker,
        onVerticalDragStart: _handleDragStart,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        child: Container(
          height: 24,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: _isDragging ? AppColors.accent : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDragging ? AppColors.accent : AppColors.shadowDark,
              width: 1,
            ),
            boxShadow: _isDragging
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.drag_handle,
                size: 16,
                color: _isDragging ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                TimeUtils.formatTime(widget.time),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _isDragging ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TimeHandleRow extends StatelessWidget {
  final DateTime time;
  final void Function(DateTime newTime) onTimeChanged;
  final DateTime minTime;
  final DateTime maxTime;
  final double heightPerMinute;

  const TimeHandleRow({
    super.key,
    required this.time,
    required this.onTimeChanged,
    required this.minTime,
    required this.maxTime,
    required this.heightPerMinute,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Time label on the left
        SizedBox(
          width: 50,
          child: Text(
            TimeUtils.formatTime(time),
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 8),
        // Draggable handle
        Expanded(
          child: DraggableTimeHandle(
            time: time,
            onTimeChanged: onTimeChanged,
            heightPerMinute: heightPerMinute,
            minTime: minTime,
            maxTime: maxTime,
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
