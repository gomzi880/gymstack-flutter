import 'package:url_launcher/url_launcher.dart';

/// Helper to normalize phone numbers and open WhatsApp on Android and iOS.
class WhatsAppHelper {
  WhatsAppHelper._();

  /// Returns digits with country code (`91` prefix for 10-digit numbers),
  /// or `null` if [rawPhone] has fewer than 10 digits.
  static String? normalizePhone(String? rawPhone) {
    if (rawPhone == null) return null;
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) return null;
    if (digits.length == 10) return '91$digits';
    if (digits.length == 11 && digits.startsWith('0')) {
      return '91${digits.substring(1)}';
    }
    return digits;
  }

  static Uri? buildWaMeUri({
    required String? phone,
    String message = '',
  }) {
    final normalized = normalizePhone(phone);
    if (normalized == null) return null;
    return Uri.https(
      'wa.me',
      '/$normalized',
      message.isNotEmpty ? {'text': message} : null,
    );
  }

  static Future<bool> sendMessage({
    required String? phone,
    required String message,
  }) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) return false;

    final waMe = buildWaMeUri(phone: normalized, message: message);
    if (waMe != null) {
      try {
        if (await launchUrl(waMe, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (_) {
        // Fall through to native whatsapp:// scheme
      }
    }

    final nativeUri = Uri.parse(
      'whatsapp://send?phone=$normalized&text=${Uri.encodeComponent(message)}',
    );
    try {
      return await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
