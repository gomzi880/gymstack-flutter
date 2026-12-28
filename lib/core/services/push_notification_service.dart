import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../network/api_service.dart';
import 'local_notification_service.dart';
import 'session_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('FCM background init skipped: $e');
    }
  }
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  bool _initialized = false;
  bool _firebaseAvailable = false;
  String? _currentToken;
  UserSession? _activeSession;

  final StreamController<RemoteMessage> _foregroundMessageController =
      StreamController<RemoteMessage>.broadcast();

  Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundMessageController.stream;

  bool get isFirebaseAvailable => _firebaseAvailable;
  String? get currentToken => _currentToken;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // Android-first rollout: skip iOS/web until Apple Developer subscription is added.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseAvailable = true;
    } catch (e) {
      _firebaseAvailable = false;
      if (kDebugMode) {
        debugPrint(
          'Firebase not initialized (add android/app/google-services.json): $e',
        );
      }
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await LocalNotificationService.instance.requestPermissions();

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        _foregroundMessageController.add(message);

        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'GymStack Alert';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            'You have a new notification.';

        await LocalNotificationService.instance.showAlertNotification(
          title: title,
          message: body,
        );
      });

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        _currentToken = newToken;
        final session = _activeSession;
        if (session != null) {
          await _uploadToken(session, newToken);
        }
      });

      _currentToken = await FirebaseMessaging.instance.getToken();
      if (kDebugMode && _currentToken != null) {
        debugPrint('FCM Android token ready.');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PushNotificationService setup warning: $e');
      }
    }
  }

  Future<void> syncSession(UserSession session) async {
    _activeSession = session;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (!_firebaseAvailable) {
      await init();
    }
    if (!_firebaseAvailable) return;

    try {
      _currentToken ??= await FirebaseMessaging.instance.getToken();
      final token = _currentToken;
      if (token != null && token.isNotEmpty) {
        await _uploadToken(session, token);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('FCM token sync error: $e');
      }
    }
  }

  Future<void> _uploadToken(UserSession session, String token) async {
    try {
      if (session.isMember) {
        if (session.memberId <= 0) return;
        await ApiService.instance.registerMemberDeviceToken(
          memberId: session.memberId,
          token: token,
          platform: 'android',
        );
      } else {
        if (session.authToken == null || session.authToken!.isEmpty) return;
        await ApiService.instance.registerOwnerDeviceToken(
          token: token,
          platform: 'android',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to register device push token on server: $e');
      }
    }
  }

  Future<void> unregisterSession(UserSession session) async {
    _activeSession = null;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (!_firebaseAvailable) return;

    try {
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await ApiService.instance.removeDeviceToken(
        token: token,
        isMember: session.isMember,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to remove device push token: $e');
      }
    }
  }
}
