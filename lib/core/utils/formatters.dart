import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static String compactNumber(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toString();
  }

  static String formatUnixDate(int unixSeconds) {
    if (unixSeconds <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
    return DateFormat('yyyy-MM-dd HH:mm').format(dt.toLocal());
  }

  static String relativeUnixTime(int unixSeconds) {
    if (unixSeconds <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000);
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  static String detailedRelativeUnixTime(int unixSeconds, {DateTime? now}) {
    if (unixSeconds <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000).toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final diff = ref.difference(dt);
    if (diff.isNegative || diff.inSeconds < 60) return 'just now';

    var years = ref.year - dt.year;
    var months = ref.month - dt.month;
    var days = ref.day - dt.day;
    if (days < 0) {
      final prevMonthDays = DateTime(ref.year, ref.month, 0).day;
      days += prevMonthDays;
      months -= 1;
    }
    if (months < 0) {
      months += 12;
      years -= 1;
    }

    if (years <= 0 && months <= 0 && days <= 0) {
      return diff.inHours > 0 ? '${diff.inHours}h ago' : '${diff.inMinutes}m ago';
    }

    final parts = <String>[
      if (years > 0) '${years}y',
      if (months > 0) '${months}mo',
      if (days > 0) '${days}d',
    ];
    return '${parts.join(' ')} ago';
  }

  static String formatFullUploadDate(int unixSeconds, {DateTime? now}) {
    if (unixSeconds <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000).toLocal();
    final dateStr = DateFormat('d MMM yyyy').format(dt);
    final rel = detailedRelativeUnixTime(unixSeconds, now: now);
    return '$dateStr • $rel';
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String relativeIsoTime(String? iso, {DateTime? now}) {
    if (iso == null || iso.trim().isEmpty) return '-';
    final dt = DateTime.tryParse(iso.trim());
    if (dt == null) return '-';
    final ref = now ?? DateTime.now();
    final diff = ref.difference(dt.toLocal());
    if (diff.isNegative || diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 30) return '${diff.inDays}d ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  static String formatIsoDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '-';
    final dt = DateTime.tryParse(iso.trim());
    if (dt == null) return '-';
    return DateFormat('d MMM yyyy').format(dt.toLocal());
  }
}
