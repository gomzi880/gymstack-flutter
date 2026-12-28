import 'dart:async';
import 'session_service.dart';

/// No-op push service used for unsigned iOS Sideloadly CI builds until
/// an Apple Developer APNs subscription is configured.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final StreamController<dynamic> _controller =
      StreamController<dynamic>.broadcast();

  Stream<dynamic> get onForegroundMessage => _controller.stream;
  bool get isFirebaseAvailable => false;
  String? get currentToken => null;

  Future<void> init() async {}
  Future<void> syncSession(UserSession session) async {}
  Future<void> unregisterSession(UserSession session) async {}
}
