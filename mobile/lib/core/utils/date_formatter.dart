import 'package:intl/intl.dart';

/// Current UI language, kept in sync by the app shell (see app.dart).
String appLanguageCode = 'en';

bool get _fa => appLanguageCode == 'fa';

String _faDigits(String s) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => fa[int.parse(m[0]!)]);
}

/// "2m ago" / "۲ دقیقه پیش", following the app language.
String formatRelativeTime(String isoString) {
  final date = DateTime.tryParse(isoString);
  if (date == null) return isoString;

  final diff = DateTime.now().toUtc().difference(date.toUtc());
  if (_fa) {
    String p(int n, String unit) => '${_faDigits('$n')} $unit پیش';
    if (diff.inSeconds < 10) return 'همین الان';
    if (diff.inSeconds < 60) return p(diff.inSeconds, 'ثانیه');
    if (diff.inMinutes < 60) return p(diff.inMinutes, 'دقیقه');
    if (diff.inHours < 24) return p(diff.inHours, 'ساعت');
    if (diff.inDays < 7) return p(diff.inDays, 'روز');
    return _faDigits(DateFormat('yyyy/MM/dd').format(date.toLocal()));
  }
  if (diff.inSeconds < 10) return 'just now';
  if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('MMM d, yyyy').format(date.toLocal());
}

String formatDateTime(String isoString) {
  final date = DateTime.tryParse(isoString);
  if (date == null) return isoString;
  final s = DateFormat('yyyy/MM/dd HH:mm').format(date.toLocal());
  return _fa ? _faDigits(s) : DateFormat('MMM d, yyyy HH:mm').format(date.toLocal());
}

/// "14:05" (local), Persian digits in Persian.
String formatClock(String isoString) {
  final date = DateTime.tryParse(isoString);
  if (date == null) return isoString;
  final s = DateFormat('HH:mm').format(date.toLocal());
  return _fa ? _faDigits(s) : s;
}

/// "2h 15m" / "۲ ساعت و ۱۵ دقیقه".
String formatDuration(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  if (_fa) {
    if (h == 0) return '${_faDigits('$m')} دقیقه';
    return m == 0 ? '${_faDigits('$h')} ساعت' : '${_faDigits('$h')} ساعت و ${_faDigits('$m')} دقیقه';
  }
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}
