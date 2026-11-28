import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

final _dayHeaderFormat = DateFormat('EEE d MMM', 'en_US');
final _fullDateFormat = DateFormat('EEE d MMM', 'en_US');
final _timeFormat = DateFormat('h:mm a', 'en_US');
final _shortDateFormat = DateFormat('d MMM', 'en_US');

/// "Sat 19 Dec" — en-GB day order.
String dayHeader(DateTime local) => _dayHeaderFormat.format(local);

/// "6:10 am", lowercase.
String timeLabel(DateTime local) => _timeFormat.format(local).toLowerCase();

/// "Mon 21 Dec, 7:00 am", or "Mon 21 Dec" for an all-day point.
String dateTimeLabel(DateTime local, {required bool allDay}) {
  final date = _fullDateFormat.format(local);
  return allDay ? date : '$date, ${timeLabel(local)}';
}

/// The right-hand label on a point tile in a time-sorted section.
String tileTimeLabel(DateTime? local, {required bool allDay}) {
  if (local == null) return '';
  return allDay ? 'All day' : timeLabel(local);
}

/// "just now", "yesterday", "2 days ago", "1 week ago".
String relativeTime(DateTime when, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final difference = reference.difference(when);

  if (difference.inSeconds < 60) return 'just now';
  if (difference.inMinutes < 60) {
    final n = difference.inMinutes;
    return n == 1 ? '1 minute ago' : '$n minutes ago';
  }

  final days = _calendarDaysBetween(when, reference);
  if (days == 0) {
    final n = difference.inHours;
    return n <= 1 ? '1 hour ago' : '$n hours ago';
  }
  if (days == 1) return 'yesterday';
  if (days < 7) return '$days days ago';
  if (days < 14) return '1 week ago';
  if (days < 56) return '${days ~/ 7} weeks ago';
  return _shortDateFormat.format(when);
}

int _calendarDaysBetween(DateTime from, DateTime to) {
  final a = DateTime(from.year, from.month, from.day);
  final b = DateTime(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// The host of a link, without `www.` — "maps.app.goo.gl".
String linkDomain(String url) {
  final uri = Uri.tryParse(_withScheme(url));
  final host = uri?.host ?? '';
  if (host.isEmpty) return url;
  return host.startsWith('www.') ? host.substring(4) : host;
}

Uri? linkUri(String url) => Uri.tryParse(_withScheme(url));

String _withScheme(String url) {
  final trimmed = url.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  return 'https://$trimmed';
}

/// Maps, YouTube, Spotify and Instagram get their own icon; everything
/// else is a plain link. (Lucide dropped its brand glyphs, so YouTube and
/// Instagram use the nearest line icons.)
IconData linkIcon(String url) {
  final host = linkDomain(url).toLowerCase();
  if (host.contains('goo.gl') ||
      host.contains('google.') && url.contains('maps') ||
      host.contains('maps')) {
    return LucideIcons.mapPin;
  }
  if (host.contains('youtube') || host.contains('youtu.be')) {
    return LucideIcons.circlePlay;
  }
  if (host.contains('spotify')) return LucideIcons.music;
  if (host.contains('instagram')) return LucideIcons.camera;
  return LucideIcons.link;
}

/// "4/6 joined".
String joinedLabel(int members, int max) => '$members/$max joined';

String pluralise(int count, String singular, String plural) =>
    count == 1 ? '$count $singular' : '$count $plural';
