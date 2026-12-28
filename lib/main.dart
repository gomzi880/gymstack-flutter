import 'package:flutter/material.dart';
import 'app/theme/app_theme.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/session_service.dart';
import 'features/auth/welcome_screen.dart';
import 'features/shell/main_shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.instance.init();
  await PushNotificationService.instance.init();
  final existingSession = await SessionService.instance.loadSession();

  runApp(GymStackApp(initialSession: existingSession));
}

class GymStackApp extends StatelessWidget {
  final UserSession? initialSession;

  const GymStackApp({super.key, this.initialSession});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GymStack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: initialSession != null
          ? MainShellScreen(session: initialSession!)
          : const WelcomeScreen(),
    );
  }
}
