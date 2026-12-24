/// Shared application-level constants for GymStack.
class AppConstants {
  AppConstants._();

  /// Support contact email address.
  static const String supportEmail = 'support@gymstack.in';

  /// Default Customer Service WhatsApp number (+91-XXXXXXXXXX placeholder until updated).
  /// Live values can also be overridden dynamically via `GET /api/support-config`.
  static const String supportWhatsAppNumber = '+91-XXXXXXXXXX';

  /// Default pre-filled message when launching Customer Service WhatsApp chat.
  static const String supportWhatsAppDefaultMessage =
      'Hello GymStack Support, I need assistance with my GymStack account.';
}
