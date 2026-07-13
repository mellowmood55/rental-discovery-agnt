import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

final _kesFormat = NumberFormat.currency(
  locale: 'en_KE',
  symbol: 'KES ',
  decimalDigits: 0,
);

String formatKes(int amount) => _kesFormat.format(amount);

String normalizeKenyanPhone(String input) {
  final digits = input.replaceAll(RegExp(r'[^\d+]'), '');
  if (digits.startsWith('+254')) return digits;
  if (digits.startsWith('254')) return '+$digits';
  if (digits.startsWith('0') && digits.length >= 10) {
    return '+254${digits.substring(1)}';
  }
  if (digits.length == 9) return '+254$digits';
  return digits.startsWith('+') ? digits : '+$digits';
}

String phoneForWhatsApp(String phone) {
  return normalizeKenyanPhone(phone).replaceAll('+', '');
}

Future<void> launchPhoneCall(String phone) async {
  final uri = Uri(scheme: 'tel', path: normalizeKenyanPhone(phone));
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}

Future<void> launchWhatsApp(String phone, {String? message}) async {
  final encoded = Uri.encodeComponent(
    message ?? 'Hi, I saw your vacant unit on NyumbaFind.',
  );
  final uri = Uri.parse(
    'https://wa.me/${phoneForWhatsApp(phone)}?text=$encoded',
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

String bedroomsLabel(int bedrooms) {
  if (bedrooms == 0) return 'Bedsitter';
  if (bedrooms == 1) return '1 bedroom';
  return '$bedrooms bedrooms';
}
