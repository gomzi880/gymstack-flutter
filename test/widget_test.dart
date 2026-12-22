import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gymstack_flutter/app/theme/app_theme.dart';
import 'package:gymstack_flutter/core/utils/date_utils.dart';
import 'package:gymstack_flutter/core/utils/html_utils.dart';
import 'package:gymstack_flutter/core/utils/image_url_helper.dart';
import 'package:gymstack_flutter/core/utils/password_strength.dart';
import 'package:gymstack_flutter/core/services/location_service.dart';
import 'package:gymstack_flutter/core/services/session_service.dart';
import 'package:gymstack_flutter/data/models/models.dart';
import 'package:gymstack_flutter/features/auth/login_screen.dart';
import 'package:gymstack_flutter/features/auth/welcome_screen.dart';
import 'package:gymstack_flutter/features/member/member_checkin_tab.dart';
import 'package:gymstack_flutter/features/member/member_dashboard_tab.dart';

void main() {
  group('AppDateUtils', () {
    test('formats yyyy-MM-dd to dd-MM-yyyy and back', () {
      expect(AppDateUtils.formatToDDMMYYYY('2026-08-03'), '03-08-2026');
      expect(AppDateUtils.formatToYYYYMMDD('03-08-2026'), '2026-08-03');
      expect(AppDateUtils.formatToDDMMYYYY(null), 'N/A');
    });

    test('formats INR currency correctly', () {
      expect(AppDateUtils.formatINR(1500), '₹1,500.00');
      expect(AppDateUtils.formatINR(1500, decimals: 0), '₹1,500');
    });
  });

  group('HtmlUtils', () {
    test('strips HTML tags cleanly', () {
      const html = '<p>Chest Day<br/>Bench Press</p>';
      expect(HtmlUtils.formatPlanContent(html), 'Chest Day\nBench Press');
    });

    test('parses structured JSON workout splits cleanly', () {
      const jsonStr =
          '[{"dayName":"Day 1: Pull Focus","exercises":[{"name":"Lat Pulldown","sets":4,"reps":"8-12","rest":90,"type":"Normal","progression":"Add +2.5kg weekly"}]}]';
      final parsed = HtmlUtils.formatPlanContent(jsonStr);
      expect(parsed, contains('DAY 1: PULL FOCUS'));
      expect(parsed, contains('Lat Pulldown: 4 sets × 8-12 reps (90s rest)'));
      expect(parsed, contains('Add +2.5kg weekly'));
    });
  });

  group('Models & ImageUrlHelper', () {
    test('Product.isVisible handles bool, int, string, and null', () {
      expect(Product(isVisibleToMembers: true).isVisible, isTrue);
      expect(Product(isVisibleToMembers: 1).isVisible, isTrue);
      expect(Product(isVisibleToMembers: '1').isVisible, isTrue);
      expect(Product(isVisibleToMembers: 'true').isVisible, isTrue);
      expect(Product(isVisibleToMembers: 0).isVisible, isFalse);
      expect(Product(isVisibleToMembers: false).isVisible, isFalse);
      expect(Product(isVisibleToMembers: null).isVisible, isTrue);
    });

    test('ImageUrlHelper resolves relative paths and replaces localhost', () {
      expect(
        ImageUrlHelper.resolve('/storage/avatars/1.png'),
        'https://manage.gymstack.in/storage/avatars/1.png',
      );
      expect(
        ImageUrlHelper.resolve('http://localhost:8000/storage/a.jpg'),
        'https://manage.gymstack.in/storage/a.jpg',
      );
    });

    test('Member.fromJson parses nested invoices, measurements, and plans', () {
      final member = Member.fromJson({
        'id': 5,
        'member_id': 'GS-5',
        'name': 'Alex',
        'MembershipName': 'Gold Annual',
        'balance_amount': '450.50',
        'invoices': [
          {'id': 1, 'date': '2026-08-01', 'amount': 1500, 'status': 'paid'}
        ],
        'body_measurements': [
          {'id': 2, 'member_id': 5, 'metric': 'Weight', 'value': '72', 'unit': 'kg'}
        ],
      });
      expect(member.id, 5);
      expect(member.dueAmount, 450.5);
      expect(member.invoices?.length, 1);
      expect(member.bodyMeasurements?.first.value, '72');
    });
  });

  group('Widget Parity Tests', () {
    testWidgets('WelcomeScreen role toggle and member alert dialog work',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const WelcomeScreen(),
        ),
      );

      expect(find.text('CHOOSE YOUR VANTAGE POINT'), findsOneWidget);
      expect(find.text('Gym Owner'), findsOneWidget);
      expect(find.text('Gym Member'), findsOneWidget);

      await tester.tap(find.text('Gym Member'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Register Your Gym'));
      await tester.tap(find.text('Register Your Gym'));
      await tester.pumpAndSettle();

      expect(find.text('Gym Member Account'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    });

    testWidgets('LoginScreen validates empty credentials and shows member hint',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(role: 'member', title: 'Gym Member Login'),
        ),
      );

      expect(find.text('Gym Member Login'), findsOneWidget);
      expect(find.text('Member ID or Phone'), findsOneWidget);

      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Field cannot be empty'), findsOneWidget);
      expect(find.text('Password cannot be empty'), findsOneWidget);
    });

    test('SimpleResponse and GymDetails parse geo-fence fields correctly', () {
      final gym = GymDetails.fromJson({
        'id': 12,
        'name': 'Iron Yard',
        'latitude': '23.14443440',
        'longitude': '77.40023780',
        'allowed_radius': 50,
      });
      expect(gym.latitude, '23.14443440');
      expect(gym.longitude, '77.40023780');
      expect(gym.allowedRadius, 50);

      final denied = SimpleResponse.fromJson(
        {
          'success': false,
          'message': 'You are 180m away from the gym.',
          'distance_meters': 180,
          'allowed_radius': 50,
        },
        defaultSuccess: false,
      );
      expect(denied.success, isFalse);
      expect(denied.distanceMeters, 180);
      expect(denied.allowedRadius, 50);
    });

    test('LocationService uses override point when provided', () async {
      LocationService.instance.debugLocationOverride = () async =>
          const GeoPoint(latitude: 23.1444, longitude: 77.4002);
      addTearDown(() => LocationService.instance.debugLocationOverride = null);

      final point = await LocationService.instance.getCurrentLocation();
      expect(point.latitude, closeTo(23.1444, 0.0001));
      expect(point.longitude, closeTo(77.4002, 0.0001));
    });

    testWidgets('MemberCheckinTab renders GPS Geo-Fencing Attendance card',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: MemberCheckinTab(memberId: 0, userName: 'Alex'),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('GPS Geo-Fencing Attendance'), findsOneWidget);
      expect(find.text('Mark Attendance via GPS'), findsOneWidget);
      expect(find.text('My Check-in Pass'), findsOneWidget);
    });

    test('evaluatePasswordStrength scores Weak, Fair, Good, and Strong tiers',
        () {
      expect(evaluatePasswordStrength('').score, 0);
      expect(evaluatePasswordStrength('123').label, 'Weak');
      expect(evaluatePasswordStrength('abcdef').label, 'Fair');
      expect(evaluatePasswordStrength('Abc12345').label, 'Good');
      expect(evaluatePasswordStrength('GymStack@2026').label, 'Strong');
    });

    test('SessionService stores member and owner sessions and clears on logout',
        () async {
      SharedPreferences.setMockInitialValues({});

      await SessionService.instance.saveSession(
        const UserSession(
          userName: 'Alex Member',
          userRole: 'member',
          gymName: 'GymStack',
          memberId: 42,
          loginIdentifier: '9876543210',
        ),
      );
      final restoredMember = await SessionService.instance.loadSession();
      expect(restoredMember, isNotNull);
      expect(restoredMember!.isMember, isTrue);
      expect(restoredMember.memberId, 42);
      expect(restoredMember.loginIdentifier, '9876543210');

      await SessionService.instance.clearSession();
      expect(await SessionService.instance.loadSession(), isNull);

      await SessionService.instance.saveSession(
        const UserSession(
          authToken: 'tok_abc123',
          userName: 'Owner',
          userRole: 'owner',
          gymName: 'Iron Gym',
          memberId: 0,
          loginIdentifier: 'owner@gym.com',
        ),
      );
      final restoredOwner = await SessionService.instance.loadSession();
      expect(restoredOwner, isNotNull);
      expect(restoredOwner!.isMember, isFalse);
      expect(restoredOwner.authToken, 'tok_abc123');
    });

    testWidgets(
        'MemberDashboardTab opens Change Password dialog with live strength meter',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: MemberDashboardTab(
              memberId: 0,
              initialMemberName: 'Alex',
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.scrollUntilVisible(find.text('Change Password'), 300);
      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      expect(
        find.text('Previous Password / DOB (YYYYMMDD)'),
        findsOneWidget,
      );
      expect(find.text('Enter a password'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'New Password'),
        'Gym@2026!',
      );
      await tester.pump();
      expect(find.text('Strong'), findsOneWidget);

      await tester.tap(find.text('Update Password'));
      await tester.pump();
      expect(find.text('Please enter your previous password.'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
  });
}
