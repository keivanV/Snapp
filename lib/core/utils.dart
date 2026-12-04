import 'dart:math';
import 'package:flutter/services.dart';

/// Persian formatting helpers (digits, money, Jalali dates).
class Fa {
  static const _fa = '۰۱۲۳۴۵۶۷۸۹';
  static const _en = '0123456789';
  static const _ar = '٠١٢٣٤٥٦٧٨٩';

  /// Converts latin digits to Persian digits.
  static String digits(Object? v) {
    final s = '$v';
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      final i = _en.indexOf(ch);
      b.write(i >= 0 ? _fa[i] : ch);
    }
    return b.toString();
  }

  /// Converts Persian/Arabic digits to latin digits.
  static String toEn(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      final ch = String.fromCharCode(r);
      var i = _fa.indexOf(ch);
      if (i < 0) i = _ar.indexOf(ch);
      b.write(i >= 0 ? _en[i] : ch);
    }
    return b.toString();
  }

  static String money(num v) {
    final neg = v < 0;
    final s = v.abs().round().toString();
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) out.write('٬');
      out.write(s[i]);
    }
    return digits('${neg ? '-' : ''}$out');
  }

  static String toman(num v) => '${money(v)} تومان';

  static String km(double v) =>
      '${digits(v.toStringAsFixed(1).replaceAll('.', '٫'))} کیلومتر';

  static String mins(double m) {
    final r = m.round();
    if (r < 1) return 'کمتر از ۱ دقیقه';
    if (r < 60) return '${digits(r)} دقیقه';
    final h = r ~/ 60;
    final mm = r % 60;
    return mm == 0 ? '${digits(h)} ساعت' : '${digits(h)} ساعت و ${digits(mm)} دقیقه';
  }

  static String secs(int s) {
    if (s < 0) s = 0;
    final m = s ~/ 60;
    final r = s % 60;
    return digits('${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}');
  }

  static const months = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
  ];

  /// Gregorian -> Jalali [year, month, day].
  static List<int> toJalali(int gy, int gm, int gd) {
    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    final gy2 = gm > 2 ? gy + 1 : gy;
    var days = 355666 +
        (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) +
        gd +
        gdm[gm - 1];
    var jy = -1595 + (33 * (days ~/ 12053));
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    int jm, jd;
    if (days < 186) {
      jm = 1 + days ~/ 31;
      jd = 1 + days % 31;
    } else {
      jm = 7 + (days - 186) ~/ 30;
      jd = 1 + (days - 186) % 30;
    }
    return [jy, jm, jd];
  }

  static String date(DateTime d) {
    final j = toJalali(d.year, d.month, d.day);
    return '${digits(j[2])} ${months[j[1] - 1]} ${digits(j[0])}';
  }

  static String shortDate(DateTime d) {
    final j = toJalali(d.year, d.month, d.day);
    return '${digits(j[2])} ${months[j[1] - 1]}';
  }

  static String clock(DateTime d, {bool seconds = false}) {
    String two(int v) => v.toString().padLeft(2, '0');
    return digits(seconds
        ? '${two(d.hour)}:${two(d.minute)}:${two(d.second)}'
        : '${two(d.hour)}:${two(d.minute)}');
  }

  static String dateTime(DateTime d) => '${date(d)} • ${clock(d)}';

  static String dayLabel(DateTime d) {
    final now = DateTime.now();
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(d.year, d.month, d.day);
    final diff = a.difference(b).inDays;
    if (diff == 0) return 'امروز';
    if (diff == 1) return 'دیروز';
    return shortDate(d);
  }
}

/// Small math helpers.
double clamp01(double v) => max(0.0, min(1.0, v));

/// Keeps only digits (latin / Persian / Arabic) and shows them as Persian digits while typing.
class FaDigitsFormatter extends TextInputFormatter {
  const FaDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final b = StringBuffer();
    for (final r in newValue.text.runes) {
      final ch = String.fromCharCode(r);
      final en = Fa.toEn(ch);
      if (RegExp(r'^[0-9]$').hasMatch(en)) b.write(Fa.digits(en));
    }
    final out = b.toString();
    var off = newValue.selection.end;
    if (off < 0 || off > out.length) off = out.length;
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: off),
    );
  }
}
