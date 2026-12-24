import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// The 6 official ShopyTadz categories (no auctions).
enum AdCategory {
  realEstate(
    id: 'real_estate',
    label: 'عقارات',
    subtitle: 'شقق، منازل، محلات، أراضي',
    icon: Icons.home_work_rounded,
    color: Color(0xFF059669),
  ),
  cars(
    id: 'cars',
    label: 'سيارات',
    subtitle: 'سيارات، دراجات، مركبات',
    icon: Icons.directions_car_filled_rounded,
    color: Color(0xFF0F3D5E),
  ),
  electronics(
    id: 'electronics',
    label: 'إلكترونيات وهواتف',
    subtitle: 'موبايلات، لابتوب، أجهزة منزلية',
    icon: Icons.devices_rounded,
    color: Color(0xFF2563EB),
  ),
  machinery(
    id: 'machinery',
    label: 'آلات ومعدات',
    subtitle: 'بناء، زراعة، صناعة، مولدات وطاقة',
    icon: Icons.precision_manufacturing_rounded,
    color: Color(0xFFD97706),
  ),
  tutors(
    id: 'tutors',
    label: 'مقدمي الدروس الخاصة',
    subtitle: 'جميع المواد والمراحل الدراسية',
    icon: Icons.school_rounded,
    color: Color(0xFF7C3AED),
  ),
  jobs(
    id: 'jobs',
    label: 'إعلانات وظائف',
    subtitle: 'فرص عمل ووظائف شاغرة',
    icon: Icons.work_rounded,
    color: Color(0xFFDB2777),
  );

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;

  const AdCategory({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  static AdCategory fromId(String id) {
    return AdCategory.values.firstWhere(
      (c) => c.id == id,
      orElse: () => AdCategory.electronics,
    );
  }
}

/// All 14 Syrian governorates.
const List<String> syrianGovernorates = [
  'دمشق',
  'ريف دمشق',
  'حلب',
  'حمص',
  'حماة',
  'اللاذقية',
  'طرطوس',
  'إدلب',
  'درعا',
  'السويداء',
  'دير الزور',
  'الحسكة',
  'الرقة',
  'القنيطرة',
];

const List<String> itemConditions = [
  'جديد',
  'مستعمل - بحالة ممتازة',
  'مستعمل',
];

const List<String> reportReasons = [
  'إعلان وهمي أو احتيال',
  'محتوى غير لائق أو مسيء',
  'سعر أو معلومات مضللة',
  'مكرر أو سبام',
  'سبب آخر',
];

/// Converts Arabic-Indic (٠-٩) and Persian (۰-۹) digits to ASCII 0-9.
String arabicToAsciiDigits(String input) {
  const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  var out = input;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
  }
  return out;
}

/// Validates and normalizes a Syrian mobile phone number to `+9639xxxxxxxx`.
/// Accepts: `09xxxxxxxx`, `9xxxxxxxx`, `+9639xxxxxxxx`, `009639xxxxxxxx`.
/// Returns `null` if invalid.
String? normalizeSyrianPhone(String raw) {
  var cleaned = arabicToAsciiDigits(raw).trim();
  cleaned = cleaned.replaceAll(RegExp(r'[\s\-\(\)]+'), '');
  if (cleaned.startsWith('00963')) {
    cleaned = cleaned.substring(5);
  } else if (cleaned.startsWith('+963')) {
    cleaned = cleaned.substring(4);
  } else if (cleaned.startsWith('963') && cleaned.length >= 12) {
    cleaned = cleaned.substring(3);
  }
  while (cleaned.startsWith('0')) {
    cleaned = cleaned.substring(1);
  }
  if (!RegExp(r'^9\d{8}$').hasMatch(cleaned)) {
    return null;
  }
  return '+963$cleaned';
}

/// Displays a normalized `+9639xxxxxxxx` as `09xx xxx xxx` for friendly UI.
String formatSyrianPhoneDisplay(String phone) {
  final norm = normalizeSyrianPhone(phone);
  if (norm == null) return phone;
  final local = '0${norm.substring(4)}'; // 09xxxxxxxx
  return '${local.substring(0, 4)} ${local.substring(4, 7)} ${local.substring(7)}';
}

/// Formats price in Syrian Pounds (ل.س) with clean thousand separators.
String formatSyp(int priceSyp, {bool negotiable = false}) {
  if (priceSyp <= 0) {
    return 'السعر عند التواصل';
  }
  final formatted = NumberFormat('#,###', 'en_US').format(priceSyp);
  return negotiable ? '$formatted ل.س (قابل للتفاوض)' : '$formatted ل.س';
}

/// Formats relative Arabic time (e.g. "منذ 5 دقائق", "منذ ساعتين").
String formatRelativeArabicTime(DateTime dateTime) {
  final diff = DateTime.now().difference(dateTime);
  if (diff.inSeconds < 60) return 'الآن';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return m == 1 ? 'منذ دقيقة' : 'منذ $m دقيقة';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    if (h == 1) return 'منذ ساعة';
    if (h == 2) return 'منذ ساعتين';
    return 'منذ $h ساعات';
  }
  if (diff.inDays < 30) {
    final d = diff.inDays;
    if (d == 1) return 'منذ يوم';
    if (d == 2) return 'منذ يومين';
    return 'منذ $d أيام';
  }
  return DateFormat('yyyy/MM/dd', 'en_US').format(dateTime);
}

/// Live thousand-separator formatter for price inputs (e.g. 1500000 -> 1,500,000).
/// Supports both ASCII (0-9) and Arabic-Indic (٠-٩) digits.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  static final _formatter = NumberFormat('#,###', 'en_US');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final ascii = arabicToAsciiDigits(newValue.text);
    final digitsOnly = ascii.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    // Cap at 13 digits to stay safely within 64-bit int range
    final capped = digitsOnly.length > 13 ? digitsOnly.substring(0, 13) : digitsOnly;
    final parsed = int.tryParse(capped);
    if (parsed == null) return oldValue;
    final formatted = _formatter.format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Phone formatter for +963 input: converts Arabic digits, automatically strips
/// leading zeros (and optional +963/00963 prefix if pasted), and caps at 9 digits (9XXXXXXXX).
class SyrianPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = arabicToAsciiDigits(newValue.text)
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00963')) {
      digits = digits.substring(5);
    } else if (digits.startsWith('963') && digits.length > 9) {
      digits = digits.substring(3);
    }
    while (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 9) {
      digits = digits.substring(0, 9);
    }
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
