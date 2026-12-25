import 'package:intl/intl.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:url_launcher/url_launcher.dart';

class NepaliDateHelper {
  static String formatDualToday() {
    final now = DateTime.now();
    final bs = now.toNepaliDateTime();
    final bsStr = NepaliDateFormat('yyyy MMMM d, EEE').format(bs);
    final adStr = DateFormat('EEE, dd MMM yyyy').format(now);
    return '$bsStr BS  •  $adStr';
  }

  static String toBsShort(String? isoAd) {
    if (isoAd == null || isoAd.trim().isEmpty) return '—';
    try {
      final dt = DateTime.parse(isoAd.substring(0, 10));
      final bs = dt.toNepaliDateTime();
      return NepaliDateFormat('yyyy-MM-dd').format(bs);
    } catch (_) {
      return isoAd;
    }
  }

  static String formatDualDate(DateTime dt) {
    final bs = dt.toNepaliDateTime();
    final bsStr = NepaliDateFormat('yyyy-MM-dd').format(bs);
    final adStr = DateFormat('yyyy-MM-dd').format(dt);
    return '$bsStr BS ($adStr)';
  }
}

class QuickActions {
  static String _cleanPhone(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9+]'), '');

  static Future<void> call(String phone) async {
    final cleaned = _cleanPhone(phone);
    if (cleaned.isEmpty) return;
    await launchUrl(Uri.parse('tel:$cleaned'),
        mode: LaunchMode.externalApplication);
  }

  static Future<void> sms(String phone, {String body = ''}) async {
    final cleaned = _cleanPhone(phone);
    if (cleaned.isEmpty) return;
    final uri = Uri(
      scheme: 'sms',
      path: cleaned,
      queryParameters: body.isNotEmpty ? {'body': body} : null,
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> whatsApp(String phone, {String message = ''}) async {
    var cleaned = _cleanPhone(phone).replaceAll('+', '');
    if (cleaned.isEmpty) return;
    if (cleaned.length == 10 && cleaned.startsWith('9')) {
      cleaned = '977$cleaned';
    }
    final uri = Uri.parse(
        'https://wa.me/$cleaned${message.isNotEmpty ? '?text=${Uri.encodeComponent(message)}' : ''}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> email(String address, {String subject = ''}) async {
    if (address.trim().isEmpty) return;
    final uri = Uri(
      scheme: 'mailto',
      path: address.trim(),
      queryParameters: subject.isNotEmpty ? {'subject': subject} : null,
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
