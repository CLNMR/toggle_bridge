import 'package:intl/intl.dart';

class TimeUtils {
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static String formatDurationShort(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  static String formatTime(DateTime time) {
    return DateFormat('HH:mm').format(time.toLocal());
  }

  static String formatTimeWithSeconds(DateTime time) {
    return DateFormat('HH:mm:ss').format(time.toLocal());
  }

  static String formatDate(DateTime date) {
    return DateFormat('EEEE, MMMM d').format(date.toLocal());
  }

  static String formatDateShort(DateTime date) {
    return DateFormat('MMM d').format(date.toLocal());
  }

  static String formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, yyyy HH:mm').format(dateTime.toLocal());
  }

  static DateTime roundToNearestMinutes(DateTime time, int minutes) {
    final totalMinutes = time.hour * 60 + time.minute;
    final roundedMinutes = ((totalMinutes / minutes).round() * minutes);
    final hours = roundedMinutes ~/ 60;
    final mins = roundedMinutes % 60;

    return DateTime(
      time.year,
      time.month,
      time.day,
      hours,
      mins,
    );
  }

  static DateTime roundTo5Minutes(DateTime time) {
    return roundToNearestMinutes(time, 5);
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59);
  }

  static Duration calculateDuration(DateTime start, DateTime? stop) {
    final end = stop ?? DateTime.now();
    return end.difference(start);
  }

  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final today = startOfDay(now);
    final dateDay = startOfDay(date);

    if (dateDay == today) {
      return 'Today';
    } else if (dateDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else if (dateDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    } else if (date.difference(today).inDays.abs() < 7) {
      return DateFormat('EEEE').format(date);
    }
    return formatDate(date);
  }

  static String timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    return formatDateShort(dateTime);
  }

  static DateTime parseTimeInput(String input, DateTime referenceDate) {
    // Parse various time formats: "14:30", "2:30 PM", "1430"
    final cleanInput = input.trim().toUpperCase();

    // Try HH:mm format
    final hhmmMatch = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(cleanInput);
    if (hhmmMatch != null) {
      final hours = int.parse(hhmmMatch.group(1)!);
      final minutes = int.parse(hhmmMatch.group(2)!);
      return DateTime(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
        hours,
        minutes,
      );
    }

    // Try H:mm AM/PM format
    final ampmMatch = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$').firstMatch(cleanInput);
    if (ampmMatch != null) {
      var hours = int.parse(ampmMatch.group(1)!);
      final minutes = int.parse(ampmMatch.group(2)!);
      final isPM = ampmMatch.group(3) == 'PM';

      if (isPM && hours != 12) hours += 12;
      if (!isPM && hours == 12) hours = 0;

      return DateTime(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
        hours,
        minutes,
      );
    }

    // Try HHmm format (military)
    final militaryMatch = RegExp(r'^(\d{4})$').firstMatch(cleanInput);
    if (militaryMatch != null) {
      final timeStr = militaryMatch.group(1)!;
      final hours = int.parse(timeStr.substring(0, 2));
      final minutes = int.parse(timeStr.substring(2));
      return DateTime(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
        hours,
        minutes,
      );
    }

    // Default: return reference date
    return referenceDate;
  }
}
