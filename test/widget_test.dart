import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymstack_flutter/app/theme/app_theme.dart';
import 'package:gymstack_flutter/core/utils/date_utils.dart';
import 'package:gymstack_flutter/core/utils/html_utils.dart';
import 'package:gymstack_flutter/core/utils/image_url_helper.dart';
import 'package:gymstack_flutter/data/models/models.dart';
import 'package:gymstack_flutter/features/auth/login_screen.dart';
import 'package:gymstack_flutter/features/auth/welcome_screen.dart';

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
  });
}
