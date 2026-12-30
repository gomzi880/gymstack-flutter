import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gymstack_flutter/app/theme/app_colors.dart';
import 'package:gymstack_flutter/app/theme/app_theme.dart';
import 'package:gymstack_flutter/core/constants/app_constants.dart';
import 'package:gymstack_flutter/core/constants/indian_locations.dart';
import 'package:gymstack_flutter/core/network/api_service.dart';
import 'package:gymstack_flutter/core/utils/date_utils.dart';
import 'package:gymstack_flutter/core/utils/html_utils.dart';
import 'package:gymstack_flutter/core/utils/image_url_helper.dart';
import 'package:gymstack_flutter/core/utils/password_strength.dart';
import 'package:gymstack_flutter/core/utils/renewal_rollover.dart';
import 'package:gymstack_flutter/core/utils/report_exporter.dart';
import 'package:gymstack_flutter/core/utils/whatsapp_helper.dart';
import 'package:gymstack_flutter/core/services/location_service.dart';
import 'package:gymstack_flutter/core/services/member_cart_service.dart';
import 'package:gymstack_flutter/core/services/session_service.dart';
import 'package:gymstack_flutter/data/models/models.dart';
import 'package:gymstack_flutter/features/auth/login_screen.dart';
import 'package:gymstack_flutter/features/auth/register_screen.dart';
import 'package:gymstack_flutter/features/auth/role_selection_screen.dart';
import 'package:gymstack_flutter/features/auth/welcome_screen.dart';
import 'package:gymstack_flutter/features/member/member_attendance_calendar_screen.dart';
import 'package:gymstack_flutter/features/member/member_checkin_tab.dart';
import 'package:gymstack_flutter/features/member/member_dashboard_tab.dart';
import 'package:gymstack_flutter/features/member/member_order_history_screen.dart';
import 'package:gymstack_flutter/features/member/member_store_tab.dart';
import 'package:gymstack_flutter/features/member/widgets/product_grid_card.dart';
import 'package:gymstack_flutter/features/owner/assign_plan_screen.dart';
import 'package:gymstack_flutter/features/owner/diets_tab.dart';
import 'package:gymstack_flutter/features/owner/gym_geo_fence_screen.dart';
import 'package:gymstack_flutter/features/owner/gym_profile_screen.dart';
import 'package:gymstack_flutter/features/owner/member_details_screen.dart';
import 'package:gymstack_flutter/features/owner/memberships_tab.dart';
import 'package:gymstack_flutter/features/owner/overview_tab.dart';
import 'package:gymstack_flutter/features/owner/owner_attendance_screen.dart';
import 'package:gymstack_flutter/features/owner/owner_plans_hub_tab.dart';
import 'package:gymstack_flutter/features/owner/owner_settings_tab.dart';
import 'package:gymstack_flutter/features/owner/store_tab.dart';
import 'package:gymstack_flutter/features/owner/trainers_screen.dart';
import 'package:gymstack_flutter/features/owner/widgets/plan_management_dialogs.dart';
import 'package:gymstack_flutter/features/owner/workouts_tab.dart';
import 'package:gymstack_flutter/features/shared/contact_support_screen.dart';
import 'package:gymstack_flutter/features/shared/member_payment_history_screen.dart';
import 'package:gymstack_flutter/features/shared/widgets/rich_text_editor_field.dart';
import 'package:gymstack_flutter/features/shell/main_shell_screen.dart';
import 'package:gymstack_flutter/features/trainer/pt_session_recorder_screen.dart';
import 'package:gymstack_flutter/features/trainer/trainer_dashboard_screen.dart';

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
    testWidgets('WelcomeScreen switches role hero images cleanly and shows member dialog',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const WelcomeScreen(),
        ),
      );

      expect(find.text('CHOOSE YOUR ACCOUNT TYPE'), findsOneWidget);
      expect(find.text('Gym Owner'), findsOneWidget);
      expect(find.text('Gym Member'), findsOneWidget);
      expect(find.text('Live Gym Analytics'), findsOneWidget);
      expect(find.text('Register Your Gym'), findsOneWidget);
      expect(find.text('Login to Your Account'), findsOneWidget);
      expect(find.byKey(const ValueKey('owner')), findsOneWidget);

      await tester.tap(find.text('Gym Member'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('member')), findsOneWidget);
      expect(find.text('Your Fitness Portal'), findsOneWidget);
      expect(find.text('Gym Member Info'), findsOneWidget);

      await tester.ensureVisible(find.text('Gym Member Info'));
      await tester.tap(find.text('Gym Member Info'));
      await tester.pumpAndSettle();

      expect(find.text('Gym Member Account'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    });

    testWidgets('LoginScreen validates empty credentials and shows role-specific background',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(role: 'member', title: 'Gym Member Login'),
        ),
      );

      expect(find.byKey(const ValueKey('login_bg_member')), findsOneWidget);
      expect(find.text('MEMBER PORTAL'), findsOneWidget);
      expect(find.text('Gym Member Login'), findsOneWidget);
      expect(find.text('Member ID or Phone'), findsOneWidget);

      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Field cannot be empty'), findsOneWidget);
      expect(find.text('Password cannot be empty'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('owner_login_screen_test'),
          theme: AppTheme.lightTheme,
          home: const LoginScreen(
            role: 'owner',
            title: 'Gym Owner / Admin Login',
          ),
        ),
      );
      expect(find.byKey(const ValueKey('login_bg_owner')), findsOneWidget);
      expect(find.text('GYM OWNER PORTAL'), findsOneWidget);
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
      expect(find.byKey(const Key('refresh_qr_btn')), findsOneWidget);
      expect(find.byKey(const Key('qr_countdown_text')), findsOneWidget);

      final encoded = MemberCheckinTab.buildQrPayload(
        memberId: 42,
        timestampSeconds: 1700000000,
      );
      expect(encoded, 'eyJpZCI6NDIsInRpbWVzdGFtcCI6MTcwMDAwMDAwMH0=');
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

      await tester.scrollUntilVisible(
        find.text('Change Password'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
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

    test('MemberCartService tracks quantities, totals, and payload', () {
      MemberCartService.instance.clear();
      addTearDown(MemberCartService.instance.clear);

      final p1 = Product(id: 101, name: 'Whey Protein', price: 2499, stock: 5);
      final p2 = Product(id: 102, name: 'Creatine', price: 899, stock: 3);

      MemberCartService.instance.addProduct(p1, quantity: 2);
      MemberCartService.instance.addProduct(p2);

      expect(MemberCartService.instance.totalCount, 3);
      expect(MemberCartService.instance.totalAmount, 5897.0);
      expect(MemberCartService.instance.toRequestCartPayload().length, 2);

      MemberCartService.instance.updateQuantity(101, 1);
      expect(MemberCartService.instance.totalCount, 2);
      expect(MemberCartService.instance.totalAmount, 3398.0);
    });

    testWidgets(
        'Amazon 2-col product grid opens Product Detail and Checkout Summary',
        (tester) async {
      MemberCartService.instance.clear();
      addTearDown(MemberCartService.instance.clear);

      final products = [
        Product(id: 1, name: 'Whey Isolate', price: 899, stock: 8),
        Product(id: 2, name: 'Gym Bottle', price: 299, stock: 12),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: AmazonProductGrid(
                    products: products,
                    memberId: 5,
                    padding: const EdgeInsets.all(12),
                  ),
                ),
                const CartSummaryBar(memberId: 5),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Whey Isolate'), findsOneWidget);
      expect(find.text('Gym Bottle'), findsOneWidget);
      expect(find.text('ADD TO CART'), findsNWidgets(2));
      expect(find.text('SEND REQUEST'), findsNWidgets(2));

      // Add item -> Checkout button & total appear cleanly without squishing
      await tester.tap(find.text('ADD TO CART').first);
      await tester.pump();
      expect(find.text('CHECKOUT'), findsOneWidget);
      expect(find.text('TOTAL VALUE (1 ITEM)'), findsOneWidget);

      // Navigate to Checkout Summary screen
      await tester.tap(find.text('CHECKOUT'));
      await tester.pumpAndSettle();
      expect(find.text('Checkout Summary'), findsOneWidget);
      expect(find.text('Total Payable Value'), findsOneWidget);
      expect(find.textContaining('Confirm & Send Request'), findsOneWidget);

      // Pop back and open Product Detail screen
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gym Bottle'));
      await tester.pumpAndSettle();
      expect(find.text('About this product'), findsOneWidget);
      expect(find.text('Send Request'), findsOneWidget);
    });

    test('WhatsAppHelper normalizes phone numbers and builds wa.me URI', () {
      expect(WhatsAppHelper.normalizePhone('9876543210'), '919876543210');
      expect(WhatsAppHelper.normalizePhone('+91 98765-43210'), '919876543210');
      expect(WhatsAppHelper.normalizePhone('09876543210'), '919876543210');
      expect(WhatsAppHelper.normalizePhone('12345'), isNull);

      final uri = WhatsAppHelper.buildWaMeUri(
        phone: '9876543210',
        message: 'Hi Member',
      );
      expect(uri.toString(), 'https://wa.me/919876543210?text=Hi+Member');
    });

    test('NotificationItem parses owner product request payload', () {
      final item = NotificationItem.fromJson({
        'id': 'req-45',
        'db_id': 45,
        'type': 'product_request',
        'title': 'Product Purchase Request: Alex',
        'message': 'Whey x1 Total: Rs.1999',
        'is_read': false,
        'time': 'Just now',
        'member': {'id': 9, 'name': 'Alex', 'mobile': '9876543210'},
      });

      expect(item.id, 45);
      expect(item.rawId, 'req-45');
      expect(item.actionId, '45');
      expect(item.type, 'product_request');
      expect(item.isRead, isFalse);
      expect(item.createdAt, 'Just now');
      expect(item.member?.mobile, '9876543210');
    });
    test('NotificationItem parses low_stock and fee_due with string IDs', () {
      final lowStock = NotificationItem.fromJson({
        'id': 'stock-12',
        'db_id': null,
        'type': 'low_stock',
        'title': 'Low Stock Warning',
        'message': 'Product tadf ad is running low on stock (2 left).',
        'is_read': false,
        'time': 'Just Now',
      });
      expect(lowStock.id, 0);
      expect(lowStock.rawId, 'stock-12');
      expect(lowStock.actionId, 'stock-12');
      expect(lowStock.type, 'low_stock');

      final feeDue = NotificationItem.fromJson({
        'id': 'fee-7',
        'db_id': null,
        'type': 'fee_due',
        'title': 'Fee Payment Due',
        'message': 'Fees due in 2 days.',
        'is_read': 0,
        'member': {'id': '9', 'name': 'Ramesh', 'mobile': '7400566414'},
      });
      expect(feeDue.id, 0);
      expect(feeDue.rawId, 'fee-7');
      expect(feeDue.member?.id, 9);
      expect(feeDue.member?.mobile, '7400566414');
    });

    testWidgets(
      'AppBar uses Dark Navy header, BottomNav has Settings instead of Logout with QR Scanner, and Drawer has Need Help',
      (WidgetTester tester) async {
        expect(
          AppTheme.lightTheme.appBarTheme.backgroundColor,
          AppColors.headerPrimary,
        );
        expect(AppColors.headerPrimary, AppColors.primaryBlue);

        const session = UserSession(
          authToken: 'token-123',
          userName: 'Gautam',
          userRole: 'owner',
          gymName: 'IronHub',
          memberId: 0,
          loginIdentifier: 'owner@ironhub.in',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MainShellScreen(session: session),
          ),
        );
        await tester.pump();

        final appBar = tester.widget<AppBar>(find.byType(AppBar));
        expect(appBar.backgroundColor, AppColors.primaryBlue);
        expect(find.byKey(const Key('header_qr_scanner_btn')), findsOneWidget);

        // Bottom Navigation Bar replaces Logout with Settings for gym owners
        final bottomNav = find.byType(BottomNavigationBar);
        expect(bottomNav, findsOneWidget);
        expect(
          find.descendant(of: bottomNav, matching: find.text('Settings')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Logout')),
          findsNothing,
        );

        // Open drawer and verify "Need Help?" is present inside the Drawer at the bottom
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Need Help?'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'OverviewTab shows license pill, Indian currency KPIs, 2x2 Quick Actions, Expiring Soon, and moves Security/Help off dashboard',
      (WidgetTester tester) async {
        expect(AppDateUtils.formatINR(7000, decimals: 0), '₹7,000');
        expect(AppDateUtils.formatINR(6200, decimals: 0), '₹6,200');

        const session = UserSession(
          authToken: 'token-123',
          userName: 'Gautam',
          userRole: 'owner',
          gymName: 'IronHub',
          memberId: 0,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: OverviewTab(
                gymName: 'IronHub',
                session: session,
                onAddMemberTap: () {},
                onWorkoutsTap: () {},
                onDietsTap: () {},
                onSendAlertShortcutTap: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byKey(const Key('dashboard_license_pill')), findsOneWidget);
        expect(find.text('0% vs last mo'), findsOneWidget);
        expect(find.text('+4% vs last mo'), findsNothing);
        expect(find.text('Active Now'), findsOneWidget);
        expect(find.text('Export Report'), findsOneWidget);
        expect(find.byKey(const Key('pending_dues_kpi_card')), findsOneWidget);
        expect(find.text('Collect Dues →'), findsOneWidget);
        expect(find.text('0 UNREAD ALERTS'), findsOneWidget);
        expect(find.text('Alert List →'), findsOneWidget);
        expect(find.text('Gym Subscription'), findsOneWidget);
        expect(find.text('Validity Remaining'), findsOneWidget);
        expect(find.text('Days Left'), findsOneWidget);
        expect(find.text('Mark Attendance'), findsOneWidget);
        expect(find.text('Add Payment'), findsOneWidget);
        expect(find.text('EXPIRING SOON (NEXT 7 DAYS)'), findsOneWidget);
        expect(find.text('Add More Plans →'), findsOneWidget);
        // Moved off home dashboard into Settings tab / Drawer
        expect(find.text('Gym Geo-Fence Location Settings'), findsNothing);
        expect(find.text('Account Security'), findsNothing);
        expect(find.text('Need Help?'), findsNothing);
      },
    );

    testWidgets(
      'ContactSupportScreen renders pre-filled form and validates empty submission',
      (WidgetTester tester) async {
        const session = UserSession(
          userName: 'Alex Member',
          userRole: 'member',
          gymName: 'IronHub',
          memberId: 0,
          loginIdentifier: 'alex@ironhub.in',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ContactSupportScreen(session: session),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Contact Customer Service'), findsOneWidget);
        expect(find.text('Get Support on WhatsApp'), findsOneWidget);
        expect(find.text('Alex Member'), findsOneWidget);
        expect(find.text('alex@ironhub.in'), findsOneWidget);
        expect(find.text('Send to Customer Service'), findsOneWidget);

        await tester.ensureVisible(find.text('Send to Customer Service'));
        await tester.tap(find.text('Send to Customer Service'));
        await tester.pump();
        expect(find.text('Please enter a subject'), findsOneWidget);
        expect(find.text('Please enter your message'), findsOneWidget);
      },
    );

    test('SubscriptionSummary & ImageUrlHelper.resolveLogoUrl parse accurately', () {
      expect(
        ImageUrlHelper.resolveLogoUrl('logos/brand.png'),
        'https://manage.gymstack.in/storage/logos/brand.png',
      );
      expect(
        ImageUrlHelper.resolveLogoUrl('storage/logos/brand.png'),
        'https://manage.gymstack.in/storage/logos/brand.png',
      );
      expect(
        ImageUrlHelper.resolveLogoUrl('https://cdn.example.com/logo.png'),
        'https://cdn.example.com/logo.png',
      );

      final summary = SubscriptionSummary.fromTransactionsJson({
        'transactions': [
          {
            'payment_status': 'Paid',
            'package': {'name': 'Pro Annual Plan'},
          },
        ],
        'subscription_status': {
          'status': 'active',
          'is_active': true,
          'expires_at': '2027-01-31',
          'remaining_days': 39,
        },
      });

      expect(summary.planName, 'Pro Annual Plan');
      expect(summary.isActive, isTrue);
      expect(summary.expiresAt, '2027-01-31');
      expect(summary.remainingDays, 39);
    });

    testWidgets(
      'Compact Owner Drawer fits all links without scrolling on 375x667, opens GymProfileScreen on logo tap, and syncs branding live',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const session = UserSession(
          authToken: 'token-123',
          userName: 'Gautam Gupta',
          userRole: 'owner',
          gymName: 'Technets',
          memberId: 0,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MainShellScreen(session: session),
          ),
        );
        await tester.pump();

        // Top Header displays fixed-size logo directly before Gym Brand Name
        expect(find.byKey(const Key('header_gym_logo')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Technets'),
          ),
          findsOneWidget,
        );

        // Open compact drawer and verify all items including Logout & Need Help fit visibly within 667px height
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final logoutInDrawer = find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Logout'),
        );
        final needHelpInDrawer = find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Need Help?'),
        );
        expect(logoutInDrawer, findsOneWidget);
        expect(needHelpInDrawer, findsOneWidget);
        expect(
          tester.getBottomRight(needHelpInDrawer).dy,
          lessThanOrEqualTo(667),
        );
        expect(
          tester.getBottomRight(logoutInDrawer).dy,
          lessThan(tester.getTopLeft(needHelpInDrawer).dy),
        );

        // Tapping sidebar logo opens Gym Profile & Settings page
        await tester.tap(find.byKey(const Key('drawer_gym_logo')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(GymProfileScreen), findsOneWidget);
        expect(find.text('Gym Profile & Settings'), findsOneWidget);
        expect(find.text('Gym Brand Name'), findsOneWidget);
        expect(find.text('Owner / Admin Name'), findsOneWidget);
        expect(find.text('Contact Telephone / Mobile'), findsOneWidget);
        expect(find.text('Gym Center Address'), findsOneWidget);
        expect(find.text('Upload Gym Logo'), findsOneWidget);

        // Pop back and allow route transition to complete cleanly on both Android and iOS runners
        Navigator.of(tester.element(find.byType(GymProfileScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        await SessionService.instance.saveSession(
          session.copyWith(
            gymName: 'Apex Barbell',
            userName: 'Gautam',
            gymLogoUrl: 'storage/logos/apex.png',
          ),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Apex Barbell'),
          ),
          findsOneWidget,
        );

        // Open drawer again, confirm Geo-Fence Location link fits and opens GymGeoFenceScreen
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final geoLink = find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Geo-Fence Location'),
        );
        expect(geoLink, findsOneWidget);
        expect(
          tester.getBottomRight(needHelpInDrawer).dy,
          lessThanOrEqualTo(667),
        );

        await tester.tap(geoLink);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(GymGeoFenceScreen), findsOneWidget);
        expect(find.text('Gym Geo-Fence Location'), findsOneWidget);
        expect(find.text('Gym Geo-Fence Location Settings'), findsOneWidget);
        expect(find.text('Capture Location'), findsOneWidget);
        expect(find.text('Save Settings'), findsOneWidget);
      },
    );

    test('WorkoutPlan and DietPlan parse is_master and gym_id flags cleanly', () {
      final masterW = WorkoutPlan.fromJson({
        'id': 1,
        'gym_id': null,
        'is_master': 1,
        'name': 'Foundation Full Body 3-Day Split',
        'level': 'Beginner',
        'duration': '45 mins',
        'exercises': '[{"dayName":"Day 1","exercises":[]}]',
      });
      expect(masterW.isMaster, isTrue);
      expect(masterW.gymId, isNull);

      final customD = DietPlan.fromJson({
        'id': 9,
        'gym_id': 4,
        'is_master': false,
        'name': 'Custom 1800 Cut',
        'calorie_target': '1800 kcal',
        'description': 'High protein meals',
      });
      expect(customD.isMaster, isFalse);
      expect(customD.gymId, 4);
    });

    testWidgets(
      'WorkoutsTab and DietsTab render Default Templates vs My Custom Gym Plans filters and Add New Plan buttons',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: WorkoutsTab()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        ScaffoldMessenger.of(
          tester.element(find.byType(WorkoutsTab)),
        ).clearSnackBars();
        await tester.pumpAndSettle();
        expect(find.textContaining('Default Templates'), findsOneWidget);
        expect(find.textContaining('My Custom Gym Plans'), findsOneWidget);
        expect(find.text('Professional'), findsOneWidget);
        expect(find.text('Add New Workout Plan'), findsOneWidget);

        await tester.tap(find.text('Add New Workout Plan'));
        await tester.pumpAndSettle();
        expect(find.byType(WorkoutPlanEditorScreen), findsOneWidget);
        expect(find.byType(RichTextEditorField), findsOneWidget);
        expect(find.text('Workout Plan Title *'), findsOneWidget);
        expect(find.text('Create Workout Plan'), findsOneWidget);

        await tester.dragUntilVisible(
          find.text('Create Workout Plan'),
          find.byType(SingleChildScrollView),
          const Offset(0, -150),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create Workout Plan'));
        await tester.pump();
        expect(
          find.text('Please fill in Name, Duration, and Exercises.'),
          findsOneWidget,
        );

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        // DietsTab Add New Diet Plan + Full-screen Rich Text Editor
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('diets_tab_test'),
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: DietsTab()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('Default Templates'), findsOneWidget);
        expect(find.textContaining('My Custom Gym Plans'), findsOneWidget);
        expect(find.text('Add New Diet Plan'), findsOneWidget);

        await tester.tap(find.text('Add New Diet Plan'));
        await tester.pumpAndSettle();
        expect(find.byType(DietPlanEditorScreen), findsOneWidget);
        expect(find.byType(RichTextEditorField), findsOneWidget);
        expect(find.text('Diet Plan Name *'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        // Master workout customization full-screen editor test
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('master_workout_edit_test'),
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => showWorkoutPlanEditorDialog(
                    ctx,
                    existing: WorkoutPlan(
                      id: 10,
                      isMaster: true,
                      name: 'Pro Hypertrophy PPL',
                      level: 'Advanced',
                      duration: '75 mins',
                      exercises: 'Squat 4x8',
                    ),
                  ),
                  child: const Text('OPEN_EDIT'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('OPEN_EDIT'));
        await tester.pumpAndSettle();
        expect(find.text('Customize Workout Plan'), findsOneWidget);
        expect(find.text('Save as Custom Gym Plan'), findsOneWidget);
        expect(
          find.textContaining('creates a separate custom copy under your gym'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'OwnerPlansHubTab, OwnerSettingsTab, and OwnerAttendanceScreen render cleanly',
      (WidgetTester tester) async {
        const session = UserSession(
          authToken: 'token-123',
          userName: 'Gautam Gupta',
          userRole: 'owner',
          gymName: 'Technets',
          memberId: 0,
          loginIdentifier: 'owner@technets.in',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: OwnerPlansHubTab()),
          ),
        );
        await tester.pump();
        expect(find.text('Memberships'), findsOneWidget);
        expect(find.text('Workouts'), findsOneWidget);
        expect(find.text('Diets'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('settings_tab_test'),
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: OwnerSettingsTab(
                session: session,
                onLogoutTap: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.dragUntilVisible(
          find.text('Account Security'),
          find.byType(ListView),
          const Offset(0, -150),
        );
        expect(find.text('Account Security'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('Need Help?'),
          find.byType(ListView),
          const Offset(0, -150),
        );
        expect(find.text('Need Help?'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('Logout from Gym Owner Account'),
          find.byType(ListView),
          const Offset(0, -150),
        );
        expect(find.text('Logout from Gym Owner Account'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('attendance_screen_test'),
            theme: AppTheme.lightTheme,
            home: const OwnerAttendanceScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('QR & Desk Attendance'), findsOneWidget);
        expect(find.text('Verify QR & Check In'), findsOneWidget);
      },
    );

    testWidgets(
      'MemberDetailsScreen renders Member Profile 360 sections with sparkline, quick stats, billing, attendance strip, and Settings nav',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final todayStr = AppDateUtils.todayYYYYMMDD();
        final richMember = Member.fromJson({
          'id': 2,
          'member_id': 'GS-2',
          'name': 'Ramesh Gupta',
          'email': 'ramesh@gmail.com',
          'mobile': '7400566414',
          'gender': 'Male',
          'group': 'Morning Batch',
          'dob': '2006-12-04',
          'created_at': '2026-03-15T10:00:00Z',
          'status': 'Active',
          'MembershipName': 'Super Master Premium',
          'date': '2027-06-05',
          'balance_amount': 5500,
          'invoices': [
            {
              'id': 11,
              'date': '2026-12-07',
              'amount': 11500,
              'paid_amount': 6000,
              'balance': 5500,
              'status': 'Partial',
            },
          ],
          'member_memberships': [
            {
              'id': 5,
              'start_date': '2026-03-15',
              'end_date': '2027-03-15',
              'total_amount': 11500,
              'paid_amount': 6000,
              'balance_amount': 5500,
              'status': 'Active',
              'membership': {'id': 1, 'name': 'Super Master Premium', 'duration': 12},
            },
          ],
          'check_ins': [
            {'id': 1, 'check_in_time': '${todayStr}T07:30:00Z', 'status': 'Allowed'},
          ],
          'body_measurements': [
            {'id': 2, 'member_id': 2, 'metric': 'Weight', 'value': '55.0', 'unit': 'kg', 'date': '2026-12-07'},
            {'id': 1, 'member_id': 2, 'metric': 'Weight', 'value': '57.5', 'unit': 'kg', 'date': '2026-11-01'},
            {'id': 3, 'member_id': 2, 'metric': 'Waist', 'value': '34.0', 'unit': 'Inch', 'date': '2026-12-07'},
            {'id': 4, 'member_id': 2, 'metric': 'Hip', 'value': '52.0', 'unit': 'Inch', 'date': '2026-12-07'},
            {'id': 5, 'member_id': 2, 'metric': 'Body Fat', 'value': '18.4', 'unit': '%', 'date': '2026-12-07'},
          ],
          'workout_plan': {
            'id': 4,
            'name': 'Athletic Performance & Power',
            'level': 'Advanced',
            'duration': '60 mins',
            'exercises': 'Squats 4x8',
          },
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MemberDetailsScreen(memberId: 2, initialMember: richMember),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Member Profile 360°'), findsOneWidget);
        expect(find.byKey(const Key('profile_header_call_btn')), findsOneWidget);
        expect(find.byKey(const Key('profile_header_whatsapp_btn')), findsOneWidget);
        expect(find.text('Ramesh Gupta'), findsOneWidget);
        expect(find.text('ACTIVE'), findsOneWidget);
        expect(find.text('Call Member'), findsOneWidget);
        expect(find.text('WhatsApp Reminder'), findsOneWidget);
        expect(find.text('Message'), findsOneWidget);
        expect(find.text('Attendance'), findsOneWidget);
        expect(find.text('Streak'), findsOneWidget);
        expect(find.text('Days Left'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('MEMBERSHIP & BILLING'), findsOneWidget);
        expect(find.text('Collect Payment'), findsOneWidget);
        expect(find.text('ATTENDANCE TRACKER'), findsOneWidget);
        expect(find.text('ACTIVE PROTOCOLS'), findsOneWidget);
        expect(find.text('+ Assign Diet Plan'), findsOneWidget);
        expect(find.text('BODY MEASUREMENTS & PROGRESS'), findsOneWidget);
        expect(find.text('-2.5 kg vs base'), findsOneWidget);

        await tester.dragUntilVisible(
          find.text('MEMBER MANAGEMENT ACTIONS'),
          find.byType(SingleChildScrollView),
          const Offset(0, -250),
        );
        expect(find.text('RENEW MEMBERSHIP'), findsOneWidget);
        expect(find.text('Record Payment'), findsOneWidget);
        expect(find.text('Attendance Log'), findsOneWidget);

        final bottomNav = find.byType(BottomNavigationBar);
        expect(
          find.descendant(of: bottomNav, matching: find.text('Settings')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Logout')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'RegisterScreen fixes City dropdown via fallback, shows Password Strength + Confirm Password, Email OTP gate, and Gmail Password Setup',
      (WidgetTester tester) async {
        expect(IndianLocations.states, contains('Maharashtra'));
        expect(IndianLocations.citiesFor('Maharashtra'), contains('Mumbai'));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RegisterScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byKey(const Key('gmail_register_btn')), findsOneWidget);
        expect(find.byKey(const Key('send_email_otp_btn')), findsOneWidget);
        expect(find.text('Verify Email Code First'), findsOneWidget);

        // Toggle Gmail ID registration mode and verify mandatory password security notice
        await tester.tap(find.byKey(const Key('gmail_register_btn')));
        await tester.pump();
        expect(find.text('Google Gmail Mode Active'), findsOneWidget);
        expect(
          find.textContaining('Set & update a password below'),
          findsOneWidget,
        );

        // Select State -> populates City dropdown cleanly even when live API fails
        final stateDropdown = find.byKey(const Key('register_state_dropdown'));
        await tester.dragUntilVisible(
          stateDropdown,
          find.byType(SingleChildScrollView),
          const Offset(0, -180),
        );
        await tester.tap(stateDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delhi').last);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 300));

        final cityDropdown = find.byKey(const Key('register_city_dropdown'));
        await tester.tap(cityDropdown);
        await tester.pumpAndSettle();
        expect(find.text('New Delhi').last, findsOneWidget);
        await tester.tap(find.text('New Delhi').last);
        await tester.pumpAndSettle();

        // Enter Password & mismatched Confirm Password -> check live strength meter & match check
        final pwdField = find.byKey(const Key('register_password_input'));
        await tester.dragUntilVisible(
          pwdField,
          find.byType(SingleChildScrollView),
          const Offset(0, -180),
        );
        await tester.enterText(pwdField, 'Strong@2026');
        await tester.pump();
        expect(find.text('Strong'), findsOneWidget);

        final confirmField =
            find.byKey(const Key('register_confirm_password_input'));
        await tester.enterText(confirmField, 'Mismatch1');
        await tester.pump();
        expect(find.text('Passwords do not match'), findsOneWidget);

        await tester.enterText(confirmField, 'Strong@2026');
        await tester.pump();
        expect(find.text('Passwords match'), findsOneWidget);
      },
    );

    test(
      'ReportExporter builds valid Excel-compatible CSV with KPI and member rows',
      () {
        final csv = ReportExporter.buildGymReportCsv(
          gymName: 'Technets',
          stats: StatsDetails(
            totalMembers: 1,
            activeMembers: 1,
            revenueCollected: 7000,
            netProfit: 5000,
            totalInvoiced: 9000,
            totalExpenses: 2000,
            expiringMemberships: 0,
            memberGrowthPct: 0,
            todayCheckins: 1,
          ),
          members: [
            Member(
              id: 2,
              memberId: 'GS-2',
              name: 'Ramesh Gupta',
              mobile: '7400566414',
              status: 'Active',
              membershipName: 'Super Master Premium',
              dueAmount: 2000,
            ),
          ],
          memberGrowthPct: 0,
          todayCheckins: 1,
        );
        expect(csv, contains('GymStack Executive Report'));
        expect(csv, contains('Technets'));
        expect(csv, contains('Ramesh Gupta'));
        expect(csv, contains('GS-2'));
      },
    );

    testWidgets(
      'MembershipsTab Add Plan, StoreTab Add Product, OwnerAttendance 0 Today, and Back Navigation work cleanly',
      (WidgetTester tester) async {
        // 1. Custom Membership Plan creation flow & Back button
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: MembershipsTab()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Add Plan'), findsOneWidget);
        await tester.tap(find.text('Add Plan'));
        await tester.pumpAndSettle();
        expect(find.byType(MembershipPlanEditorScreen), findsOneWidget);
        expect(find.text('Plan Name *'), findsOneWidget);
        expect(find.text('Price (₹ INR) *'), findsOneWidget);
        expect(find.text('Duration / Validity (Months) *'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        // 2. POS Store Catalog Add Product flow matching website fields & Back button
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('store_tab_test'),
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: StoreTab()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Add Product'), findsOneWidget);
        await tester.tap(find.text('Add Product'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductEditorScreen), findsOneWidget);
        expect(find.text('Product Name *'), findsOneWidget);
        expect(find.text('Category *'), findsOneWidget);
        expect(find.text('Low Stock Alert Threshold'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
        await tester.pumpAndSettle();

        // 3. Attendance screen defaults cleanly to 0 Today + explicit Back button
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('attendance_zero_test'),
            theme: AppTheme.lightTheme,
            home: const OwnerAttendanceScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('0 Today'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

        // 4. RoleSelectionScreen shows Back button when pushed from another route
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('role_back_test'),
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(
                      builder: (_) => const RoleSelectionScreen(),
                    ),
                  ),
                  child: const Text('OPEN_ROLES'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('OPEN_ROLES'));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'WYSIWYG RichTextEditorField hides HTML tags, MembershipPlan protects Master plans, and WhatsApp Support uses 8358826116',
      (WidgetTester tester) async {
        // 1. WYSIWYG editor shows formatted visual text without HTML tags
        final htmlOutCtrl = TextEditingController(
          text: '<h3>Day 1</h3><p><b>Squats</b> 4x10</p><ul><li>Bench</li></ul>',
        );
        addTearDown(htmlOutCtrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: RichTextEditorField(controller: htmlOutCtrl),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.textContaining('<h3>'), findsNothing);
        expect(find.textContaining('<b>'), findsNothing);
        expect(find.textContaining('<li>'), findsNothing);
        expect(find.textContaining('Squats 4x10'), findsOneWidget);
        expect(find.textContaining('• Bench'), findsOneWidget);

        // Toggle Bold and Bullet buttons -> still zero raw tags shown in editor
        await tester.tap(find.text('B'));
        await tester.pump();
        await tester.tap(find.byIcon(Icons.format_list_bulleted));
        await tester.pump();
        expect(find.textContaining('<b>'), findsNothing);
        expect(find.textContaining('<li>'), findsNothing);

        // 2. MembershipPlan distinguishes read-only Master vs Gym-owned Custom plans
        final masterMembership = MembershipPlan.fromJson({
          'id': 1,
          'gym_id': null,
          'is_master': true,
          'name': 'Monthly Basic',
          'price': 1000,
          'duration': 1,
        });
        final customMembership = MembershipPlan.fromJson({
          'id': 14,
          'gym_id': 7,
          'is_master': 0,
          'name': 'VIP Transformation',
          'price': 4999,
          'duration': 3,
        });
        expect(masterMembership.isMasterPlan, isTrue);
        expect(customMembership.isMasterPlan, isFalse);

        // 3. Support WhatsApp uses +91 8358826116
        expect(AppConstants.supportWhatsAppNumber, contains('8358826116'));
        expect(
          WhatsAppHelper.buildWaMeUri(
            phone: AppConstants.supportWhatsAppNumber,
            message: 'Help',
          ).toString(),
          'https://wa.me/918358826116?text=Help',
        );
        expect(
          ApiService.extractError(Exception('The image field must be an image.')),
          'The image field must be an image.',
        );

        // 4. Product.fromJson safely parses String numeric fields and visibility flag
        final strProduct = Product.fromJson({
          'id': '25',
          'name': 'sgjgsgs',
          'category': 'Merchandise',
          'price': '2222',
          'stock': '10',
          'min_threshold': '5',
          'image_path': 'products/demo.jpg',
          'is_visible_to_members': '0',
        });
        expect(strProduct.id, 25);
        expect(strProduct.price, 2222.0);
        expect(strProduct.stock, 10);
        expect(strProduct.minThreshold, 5);
        expect(strProduct.isVisible, isFalse);
        expect(
          ImageUrlHelper.resolve(strProduct.imagePath),
          'https://manage.gymstack.in/storage/products/demo.jpg',
        );
      },
    );

    testWidgets(
      'MemberDetailsScreen displays Top 4 Payment History and opens full list on link tap',
      (WidgetTester tester) async {
        final memberWith6Invoices = Member.fromJson({
          'id': 9,
          'member_id': 'GS-9',
          'name': 'Vikram Singh',
          'mobile': '9876543210',
          'status': 'Active',
          'invoices': [
            {'id': 101, 'date': '2026-07-01', 'amount': 1500, 'paid_amount': 1500, 'balance': 0, 'status': 'Paid', 'payment_mode': 'Cash'},
            {'id': 102, 'date': '2026-08-01', 'amount': 1500, 'paid_amount': 1500, 'balance': 0, 'status': 'Paid', 'payment_mode': 'UPI'},
            {'id': 103, 'date': '2026-09-01', 'amount': 1500, 'paid_amount': 1500, 'balance': 0, 'status': 'Paid', 'payment_mode': 'Card'},
            {'id': 104, 'date': '2026-10-01', 'amount': 1500, 'paid_amount': 1500, 'balance': 0, 'status': 'Paid', 'payment_mode': 'UPI'},
            {'id': 105, 'date': '2026-11-01', 'amount': 1500, 'paid_amount': 1000, 'balance': 500, 'status': 'Partial', 'payment_mode': 'Cash'},
            {'id': 106, 'date': '2026-12-01', 'amount': 2000, 'paid_amount': 2000, 'balance': 0, 'status': 'Paid', 'payment_mode': 'GPay'},
          ],
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MemberDetailsScreen(
              memberId: 9,
              initialMember: memberWith6Invoices,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        await tester.dragUntilVisible(
          find.text('PAYMENT HISTORY'),
          find.byType(SingleChildScrollView),
          const Offset(0, -250),
        );
        await tester.pump();

        expect(find.text('PAYMENT HISTORY'), findsOneWidget);
        expect(find.text('View Full List (6) →'), findsOneWidget);
        expect(find.textContaining('#INV-106'), findsOneWidget);
        expect(find.textContaining('#INV-105'), findsOneWidget);
        expect(find.textContaining('#INV-104'), findsOneWidget);
        expect(find.textContaining('#INV-103'), findsOneWidget);
        expect(find.textContaining('#INV-102'), findsNothing);
        expect(find.textContaining('#INV-101'), findsNothing);

        await tester.tap(find.byKey(const Key('view_full_payment_history_link')));
        await tester.pumpAndSettle();

        expect(find.byType(MemberPaymentHistoryScreen), findsOneWidget);
        expect(find.text('Payment History • Vikram Singh'), findsOneWidget);
        expect(find.textContaining('#INV-106'), findsOneWidget);
        expect(find.textContaining('#INV-101'), findsOneWidget);
      },
    );

    testWidgets(
      'Member Login Panel: clean header without static text/timer, Gym Name in Drawer, Online Store filters, Order History & Attendance Calendar',
      (WidgetTester tester) async {
        // 1. MemberProfileResponse & MemberOrder parse cleanly
        final profile = MemberProfileResponse.fromJson({
          'gym': {'id': 4, 'name': 'Apex Barbell', 'logo': 'storage/logos/a.png'},
          'occupancy_pct': 35,
          'today_checkins_count': 7,
          'total_active_members': 20,
          'invoices': [
            {
              'id': 301,
              'date': '2026-12-20',
              'amount': 2000,
              'paid_amount': 2000,
              'balance': 0,
              'status': 'Paid',
              'payment_mode': 'UPI',
            },
          ],
          'check_ins': [
            {'id': 1, 'check_in_time': '2026-12-27 07:15:00', 'status': 'Allowed'},
          ],
        });
        expect(profile.gym?.name, 'Apex Barbell');
        expect(profile.occupancyPct, 35);
        expect(profile.invoices.length, 1);
        expect(profile.checkIns.length, 1);

        final order = MemberOrder.fromJson({
          'id': 55,
          'items_summary': 'Whey Isolate x1',
          'total_amount': '2499.00',
          'status': 'Approved',
          'created_at': '2026-12-26',
        });
        expect(order.id, 55);
        expect(order.totalAmount, 2499.0);
        expect(order.status, 'Approved');

        // 2. MemberDashboardTab removes hardcoded ELITE MEMBER & Powerhouse Training Level 4 + timer
        const memberSession = UserSession(
          userName: 'Ramesh',
          userRole: 'member',
          gymName: 'Apex Barbell',
          memberId: 0,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: MemberDashboardTab(
                memberId: 0,
                initialMemberName: 'Ramesh',
                session: memberSession,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('ELITE MEMBER'), findsNothing);
        expect(find.textContaining('Powerhouse Training'), findsNothing);
        expect(find.text('OCCUPANCY'), findsNothing);
        expect(find.byType(MemberAttendanceCalendarCard), findsOneWidget);
        expect(find.text('PAYMENT HISTORY'), findsOneWidget);
        expect(find.byKey(const Key('member_view_all_payments_btn')), findsOneWidget);
        expect(find.text('Attendance Calendar'), findsAtLeastNWidgets(1));

        // 3. MainShellScreen Drawer shows member's Gym Name + Online Store + Payment History + Order History + Attendance Calendar
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('member_shell_drawer_test'),
            theme: AppTheme.lightTheme,
            home: const MainShellScreen(session: memberSession),
          ),
        );
        await tester.pump();
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Apex Barbell'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Online Store'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Payment History'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Order History'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Attendance Calendar'),
          ),
          findsOneWidget,
        );

        // 4. Online Store shows Search Bar + Price Filters (instead of Supplement Store)
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('online_store_test'),
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: MemberStoreTab(memberId: 0)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Online Store'), findsOneWidget);
        expect(find.text('Supplement Store'), findsNothing);
        expect(find.byKey(const Key('online_store_search_field')), findsOneWidget);
        expect(find.text('All Prices'), findsOneWidget);

        // 5. Order History & Attendance Calendar screens render cleanly with Back buttons
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('order_history_test'),
            theme: AppTheme.lightTheme,
            home: const MemberOrderHistoryScreen(
              memberId: 0,
              memberName: 'Ramesh',
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Order History'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('attendance_calendar_test'),
            theme: AppTheme.lightTheme,
            home: const MemberAttendanceCalendarScreen(
              memberId: 0,
              memberName: 'Ramesh',
              initialCheckIns: [],
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Attendance Calendar'), findsNWidgets(2));
        expect(find.text('0 Present'), findsOneWidget);
      },
    );

    testWidgets(
      'PT plans, Trainer Login, Isolated Trainer Dashboard, Full-screen forms, and Calendar legend',
      (WidgetTester tester) async {
        // 1. Models parse PT & Trainer payloads accurately
        final statsResp = DashboardStatsResponse.fromJson({
          'stats': {
            'total_members': 10,
            'active_members': 8,
            'revenue_collected': 25000,
            'monthly_revenue': 15000,
            'monthly_gym_revenue': 9000,
            'monthly_pt_revenue': 6000,
            'pt_alerts_count': 1,
          },
          'pt_low_session_alerts': [
            {
              'member_membership_id': 11,
              'member_id': 7,
              'member_name': 'Rohan Verma',
              'plan_name': '24-Session PT Pack',
              'trainer_name': 'Coach Vikram',
              'remaining_sessions': 2,
              'total_sessions': 24,
              'alert_reason': '2 session(s) left',
            }
          ],
        });
        expect(statsResp.stats?.monthlyGymRevenue, 9000);
        expect(statsResp.stats?.monthlyPtRevenue, 6000);
        expect(statsResp.ptLowSessionAlerts.length, 1);
        expect(statsResp.ptLowSessionAlerts.first.remainingSessions, 2);

        final membRec = MemberMembershipRecord.fromJson({
          'id': 20,
          'plan_type': 'PT',
          'trainer_id': 4,
          'trainer': {'name': 'Coach Vikram'},
          'total_sessions': 24,
          'remaining_sessions': 18,
          'membership': {'name': '24-Session PT', 'duration': 2, 'plan_type': 'PT'},
          'status': 'Active',
        });
        expect(membRec.isPt, isTrue);
        expect(membRec.trainerName, 'Coach Vikram');
        expect(membRec.remainingSessions, 18);

        // 2. WelcomeScreen surfaces clear Trainer Login link
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const WelcomeScreen(),
          ),
        );
        await tester.pump();
        expect(find.byKey(const Key('trainer_login_link')), findsOneWidget);
        expect(find.text('Trainer Login'), findsOneWidget);

        // 3. Trainer session uses isolated TrainerDashboardScreen (no Owner revenue)
        const trainerSession = UserSession(
          authToken: 'trn-tok',
          userName: 'Coach Vikram',
          userRole: 'trainer',
          gymName: 'Apex Barbell',
          memberId: 0,
          trainerId: 4,
          trainerCode: 'TRN-APX-001',
          shiftName: 'Morning',
          shiftTiming: '6:00 AM - 12:00 PM',
        );
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('trainer_shell_test'),
            theme: AppTheme.lightTheme,
            home: const MainShellScreen(session: trainerSession),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(TrainerDashboardScreen), findsOneWidget);
        expect(find.byType(BottomNavigationBar), findsOneWidget);
        expect(find.byKey(const Key('trainer_member_search_field')), findsOneWidget);
        expect(find.text('MY SHIFT'), findsOneWidget);
        expect(find.text('Morning'), findsOneWidget);
        expect(find.text('ASSIGNED PT MEMBERS'), findsOneWidget);
        expect(find.text('Monthly Revenue'), findsNothing);

        // Switch to Calendar tab on Trainer bottom navigation bar
        await tester.tap(
          find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text('Calendar'),
          ),
        );
        await tester.pump();
        expect(find.text('Member-Wise PT Calendar'), findsOneWidget);

        // Open Trainer side menu Drawer
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.descendant(
            of: find.byType(Drawer),
            matching: find.text('Record PT Session'),
          ),
          findsOneWidget,
        );

        // 4. Full-screen AssignPlanScreen renders GYM & PT toggle + Back button
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AssignPlanScreen(
              memberId: 7,
              memberName: 'Rohan Verma',
              initialPlanType: 'PT',
              plans: [
                MembershipPlan(id: 1, name: 'Gold Gym', price: 2000, durationMonths: 1, planType: 'GYM'),
                MembershipPlan(id: 2, name: '24-Session PT', price: 8000, durationMonths: 2, planType: 'PT', totalSessions: 24),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Assign PT Plan'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
        expect(find.text('Total PT Sessions (e.g. 12, 24, 36)'), findsOneWidget);

        // 5. Full-screen PtSessionRecorderScreen renders status choices + Back button
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: PtSessionRecorderScreen(
              assignedMembers: [
                TrainerAssignedSub(
                  id: 20,
                  memberId: 7,
                  memberName: 'Rohan Verma',
                  planName: '24-Session PT',
                  remainingSessions: 18,
                  totalSessions: 24,
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Record PT Session'), findsOneWidget);
        expect(find.text('COMPLETED'), findsOneWidget);
        expect(find.text('MISSED'), findsOneWidget);
        expect(find.text('CANCELLED'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

        // 6. MemberAttendanceCalendarCard distinguishes Gym Visit vs PT Session
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MemberAttendanceCalendarCard(
                  checkIns: [MemberCheckInRecord(id: 1, checkInTime: '2026-12-28 08:00:00', status: 'Allowed')],
                  ptSessionLogs: [PtSessionLog(id: 1, sessionDate: '2026-12-28', status: 'COMPLETED')],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Gym Visit'), findsOneWidget);
        expect(find.text('PT Session'), findsOneWidget);

        // 7. TrainerFormScreen opens full screen with Back button
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TrainerFormScreen(),
          ),
        );
        await tester.pump();
        expect(find.text('Add New Trainer'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

        // 8. RenewalRolloverHelper unit tests + AssignPlanScreen rollover preview
        final refToday = DateTime(2026, 12, 30);
        final gymActiveRollover = RenewalRolloverHelper.calculate(
          existingPlans: [
            MemberMembershipRecord(
              id: 101,
              planType: 'GYM',
              endDate: '2027-01-09',
              status: 'Active',
            ),
            MemberMembershipRecord(
              id: 100,
              planType: 'GYM',
              endDate: '2027-02-01',
              status: 'Rolled Over',
            ),
          ],
          planType: 'GYM',
          startDateText: '2026-12-30',
          durationMonths: 1,
          referenceDate: refToday,
        );
        expect(gymActiveRollover.carriedDays, 10);
        expect(
          RenewalRolloverHelper.formatYYYYMMDD(gymActiveRollover.endDate),
          '2027-02-08',
        );

        final expiredNoRollover = RenewalRolloverHelper.calculate(
          existingPlans: [
            MemberMembershipRecord(
              id: 102,
              planType: 'GYM',
              endDate: '2026-12-25',
              status: 'Active',
            ),
          ],
          planType: 'GYM',
          startDateText: '2026-12-30',
          durationMonths: 1,
          referenceDate: refToday,
        );
        expect(expiredNoRollover.carriedDays, 0);
        expect(
          RenewalRolloverHelper.formatYYYYMMDD(expiredNoRollover.endDate),
          '2027-01-29',
        );

        final ptActiveRollover = RenewalRolloverHelper.calculate(
          existingPlans: [
            MemberMembershipRecord(
              id: 201,
              planType: 'PT',
              endDate: '2027-01-06',
              totalSessions: 24,
              remainingSessions: 5,
              status: 'Active',
            ),
          ],
          planType: 'PT',
          startDateText: '2026-12-30',
          durationMonths: 1,
          baseSessions: 12,
          referenceDate: refToday,
        );
        expect(ptActiveRollover.carriedDays, 7);
        expect(ptActiveRollover.carriedSessions, 5);
        expect(ptActiveRollover.finalSessions, 17);
        expect(
          RenewalRolloverHelper.formatYYYYMMDD(ptActiveRollover.endDate),
          '2027-02-05',
        );

        final tenDaysAhead = DateTime.now().add(const Duration(days: 10));
        final sevenDaysAhead = DateTime.now().add(const Duration(days: 7));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: AssignPlanScreen(
              memberId: 9,
              memberName: 'Priya Nair',
              initialPlanType: 'GYM',
              plans: [
                MembershipPlan(
                  id: 1,
                  name: 'Gold Gym',
                  price: 2000,
                  durationMonths: 1,
                  planType: 'GYM',
                ),
                MembershipPlan(
                  id: 2,
                  name: '24-Session PT',
                  price: 8000,
                  durationMonths: 1,
                  planType: 'PT',
                  totalSessions: 24,
                ),
              ],
              existingPlans: [
                MemberMembershipRecord(
                  id: 10,
                  planType: 'GYM',
                  endDate: RenewalRolloverHelper.formatYYYYMMDD(tenDaysAhead),
                  status: 'Active',
                ),
                MemberMembershipRecord(
                  id: 11,
                  planType: 'PT',
                  endDate: RenewalRolloverHelper.formatYYYYMMDD(sevenDaysAhead),
                  totalSessions: 12,
                  remainingSessions: 5,
                  status: 'Active',
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Renewal Rollover Summary'), findsOneWidget);
        expect(find.text('+10 Days'), findsOneWidget);

        await tester.tap(find.text('Personal Training (PT)'));
        await tester.pump();
        expect(find.text('+7 Days • +5 Sessions'), findsOneWidget);
        expect(find.text('29 (24 + 5 carried)'), findsOneWidget);
      },
    );
  });
}
