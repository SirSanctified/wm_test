/// Turns money and times into the text the designs show.
abstract final class Formats {
  static const String _minus = '-'; // U+2212, as in the designs

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _longMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "$279.05". Write "US" in front where the designs do.
  static String usd(int cents) => _money(cents, r'$', plus: false);

  /// For screen readers: "151 dollars 99", "500 dollars", "1 dollar 5".
  static String spokenUSD(int pence) {
    final whole = pence.abs() ~/ 100;
    final rest = pence.abs() % 100;
    final dollars = '$whole ${whole == 1 ? 'dollar' : 'dollars'}';
    return rest == 0 ? dollars : '$dollars $rest';
  }

  /// "December" for 12.
  static String month(int month) => _longMonths[month - 1];

  /// "09:12", 24-hour, in the time zone of [time].
  static String time(DateTime time) =>
      '${_two(time.hour)}:${_two(time.minute)}';

  /// "Today", "Yesterday", "5 Dec", or "5 Dec 2025" in another year.
  /// [long] spells the month out: "5 December". Both dates should be local.
  static String day(DateTime date, {required DateTime now, bool long = false}) {
    // UTC dates, so a daylight-saving change can't make a day 23 hours long.
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    final month = (long ? _longMonths : _shortMonths)[date.month - 1];
    final year = date.year == now.year ? '' : ' ${date.year}';
    return '${date.day} $month$year';
  }

  /// "13 Dec, 12:00", or "13 Dec 2025, 12:00" in another year. For the
  /// transfer timeline, where an exact date reads better than "Yesterday".
  static String dateTime(DateTime date, {required DateTime now}) {
    final year = date.year == now.year ? '' : ' ${date.year}';
    return '${date.day} ${_shortMonths[date.month - 1]}$year, ${time(date)}';
  }

  static String _money(int minor, String symbol, {required bool plus}) {
    final digits = (minor.abs() ~/ 100).toString();
    final cents = _two(minor.abs() % 100);
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    final sign = minor < 0 ? _minus : (plus && minor > 0 ? '+' : '');
    return '$sign$symbol$grouped.$cents';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
