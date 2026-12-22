import 'dart:async';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/html_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../shared/widgets/plan_details_dialog.dart';
import '../shared/widgets/status_alert_dialog.dart';

/// Exact Flutter replica of `tab_member_dashboard.xml`, `item_dashboard_product.xml`,
/// `item_dashboard_payment.xml`, and `MainActivity.showMemberDashboardTab()`.
class MemberDashboardTab extends StatefulWidget {
  final int memberId;
  final String initialMemberName;
  final UserSession? session;

  const MemberDashboardTab({
    super.key,
    required this.memberId,
    required this.initialMemberName,
    this.session,
  });

  @override
  State<MemberDashboardTab> createState() => _MemberDashboardTabState();
}

class _MemberDashboardTabState extends State<MemberDashboardTab> {
  static final List<Product> _fallbackMockProducts = [
    Product(
      id: 1,
      name: 'Premium Whey Protein',
      price: 5499.0,
      stock: 10,
      imagePath:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuAqLIE2aEwtAwbHUcnR6z1emBR7J_vST9x26fAiKfMQxLR_UNTXUJ-kORrdhamFWf1rUjV6tPtTKPh7cKVBb-7qPjBMejrdUD8o_jC6qql2y1nLOJfBpGzNRRUEl2d8V8GZ9tYjZYkbZ1XZYXOddPlNMv-oEeZ8gJSlVghf6fgs9wfuLrQ9OSwY9dsdGlLlhpz27a6V8MnAqkNWGHNH-yvgZWsiP1MICCJH5pKtoF1KjkhAudOqwa9LKQ',
      isVisibleToMembers: true,
    ),
    Product(
      id: 2,
      name: 'Antigravity Lift Straps',
      price: 1999.0,
      stock: 15,
      imagePath:
          'https://lh3.googleusercontent.com/aida-public/AB6AXuA7yURlSADtjosu1IANxuYyIdlfh4V8aFf2_1XL73eZWoQEVOIs_EPW2itjJjB6MJsi_pj31MC8etWoC8RhNDeM64l08_KA4C_Fvd6wHGBi3X1YeVD8nPQVUYJJK4PPi0xpBN1saA-33Yt1Mmm7d9RgZcTXUbRyyRcemC7JU3guMHztuf9n52u5Cn6d4Yu-sb2r6NUYVkWzZAogSk9VBGPwm5Ry3vBXeVnZXEamG7cvFkTjy69CcI41Xw',
      isVisibleToMembers: true,
    ),
    Product(
      id: 3,
      name: 'Pre-Workout Elite',
      price: 3999.0,
      stock: 8,
      imagePath:
          'https://lh3.googleusercontent.com/aida-public/AB6AXu0jQy74A6aICOwGWglmgDo_jVTs1elHeg8OldFKEx2T1UCZYF1C-XtbgB6oAEexjewaNGpv3EjaYBSxenDOBnY0QMZCzuEAc3wKzYPuMU72YB_5TADpcIgWdgUGt4_S--lIkM-Bz2UZLpELIeaumGUKDtuuViE2kdvcWoPkg5fr85V2zVzuf63ursiFwM8K3ZA8fACpUOEjrAe5jsz-c2aUye1BPO6gJnpjQEipoPgvoq1PU2TNwstnQ',
      isVisibleToMembers: true,
    ),
  ];

  final Random _random = Random();
  Timer? _occupancyTimer;
  int _occupancy = 24;

  MemberProfileResponse? _profile;
  List<Product> _products = [];
  int _cartCount = 0;
  int _cartTotal = 0;
  final Set<int> _recentlyAddedIds = {};

  @override
  void initState() {
    super.initState();
    _occupancyTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      setState(() {
        _occupancy += (_random.nextDouble() * 3 - 1).toInt();
        _occupancy = _occupancy.clamp(15, 85);
      });
    });
    _loadDashboard();
  }

  @override
  void dispose() {
    _occupancyTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    if (widget.memberId <= 0) return;
    try {
      final profile = await ApiService.instance.getMemberProfile(widget.memberId);
      if (mounted) {
        setState(() => _profile = profile);
      }

      final storeList = await ApiService.instance
          .getStoreCatalog(widget.memberId.toString());
      final active = storeList.where((p) => p.isVisible).toList();
      if (mounted) {
        setState(() {
          _products = active.isNotEmpty ? active : _fallbackMockProducts;
        });
      }
    } catch (_) {
      // Keep fallback layout values cleanly
      if (mounted && _products.isEmpty) {
        setState(() => _products = _fallbackMockProducts);
      }
    }
  }

  void _addToCart(Product product) {
    setState(() {
      _cartTotal += product.price.toInt();
      _cartCount += 1;
      _recentlyAddedIds.add(product.id);
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() => _recentlyAddedIds.remove(product.id));
    });
  }

  Future<void> _proceedPayment() async {
    await showStatusAlertDialog(
      context,
      title: 'Purchase Submitted',
      message: 'Your purchase request has been submitted to the gym owner desk!',
      isSuccess: true,
    );
    if (!mounted) return;
    setState(() {
      _cartTotal = 0;
      _cartCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = _profile?.member;
    final diet = _profile?.dietPlan;
    final workout = _profile?.workoutPlan;
    final invoices = member?.invoices ?? [];
    final dueAmt = member?.dueAmount ?? 0.0;
    final avatarUrl = ImageUrlHelper.resolve(member?.imagePath);

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          children: [
            // Profile Header Card (Midnight Blue)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueDark,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.warningYellow,
                        width: 2.5,
                      ),
                    ),
                    child: ClipOval(
                      child: avatarUrl != null
                          ? CachedNetworkImage(
                              imageUrl: avatarUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Image.asset(
                                'assets/images/welcome_hero.png',
                                fit: BoxFit.cover,
                              ),
                              errorWidget: (_, __, ___) => Image.asset(
                                'assets/images/welcome_hero.png',
                                fit: BoxFit.cover,
                              ),
                            )
                          : Image.asset(
                              'assets/images/welcome_hero.png',
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.only(
                              topRight: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star,
                                size: 10,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'ELITE MEMBER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          member?.name ?? widget.initialMemberName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Powerhouse Training Level 4',
                          style: TextStyle(
                            color: AppColors.accentBlue,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      const Text(
                        'OCCUPANCY',
                        style: TextStyle(
                          color: AppColors.accentBlue,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Text(
                          '$_occupancy%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Membership & Dues Card
            _DashboardCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 20,
                        color: AppColors.warningYellow,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'MEMBERSHIP & DUES',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    member?.membershipName ?? 'No Active Plan',
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (member?.membershipEndDate != null &&
                            member!.membershipEndDate!.isNotEmpty)
                        ? 'Valid until: ${AppDateUtils.formatToDDMMYYYY(member.membershipEndDate)}'
                        : 'No active subscription plan',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  if (dueAmt > 0.0) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      color: AppColors.dashboardDueBg,
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'PENDING DUE AMOUNT',
                              style: TextStyle(
                                color: AppColors.dashboardDueText,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            AppDateUtils.formatINR(dueAmt),
                            style: const TextStyle(
                              color: AppColors.dashboardDueText,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Diet Plan Details Card
            _DashboardCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.restaurant,
                        size: 20,
                        color: AppColors.warningYellow,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'DIET PLAN DETAILS',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    diet?.name ?? 'No Diet Plan',
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    diet != null
                        ? HtmlUtils.formatPlanContent(
                            diet.description,
                            fallback:
                                'Personalized nutrition protocol assigned by your coach.',
                          )
                        : 'No nutritional schedule has been assigned to your profile yet.',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        if (diet != null) {
                          showPlanDetailsDialog(
                            context,
                            title: diet.name,
                            badge: '${diet.calorieTarget ?? "2000"} KCAL',
                            contentHtml:
                                diet.description ?? 'No description provided.',
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No diet plan assigned'),
                            ),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surfaceWhite,
                        foregroundColor: AppColors.warningYellow,
                        side: const BorderSide(color: Color(0x33000000)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'VIEW FULL PLAN',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Workout Plan Card
            _DashboardCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.fitness_center,
                        size: 20,
                        color: AppColors.warningYellow,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'WORKOUT PLAN',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    workout?.name ?? 'No Workout Plan',
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    workout != null
                        ? HtmlUtils.formatPlanContent(
                            workout.description,
                            fallback:
                                'Training split focusing on strength & progression.',
                          )
                        : 'No routine program has been assigned to your profile yet.',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    color: AppColors.welcomeBg,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'CURRENT PHASE',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          workout != null
                              ? (workout.level ?? 'Hypertrophy')
                              : 'Inactive',
                          style: const TextStyle(
                            color: AppColors.textMain,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(10),
                    color: AppColors.welcomeBg,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'INTENSITY',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          workout == null
                              ? 'None'
                              : (workout.level == 'Advanced'
                                  ? 'High (RPE 8-9)'
                                  : 'Medium (RPE 6-7)'),
                          style: const TextStyle(
                            color: AppColors.textMain,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        if (workout != null) {
                          showPlanDetailsDialog(
                            context,
                            title: workout.name,
                            badge: workout.level ?? 'Beginner',
                            contentHtml: workout.exercises ??
                                'No exercises details provided.',
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No workout plan assigned'),
                            ),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surfaceWhite,
                        foregroundColor: AppColors.warningYellow,
                        side: const BorderSide(color: Color(0x33000000)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'VIEW WORKOUT',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Gym Essentials Shop Section
            _DashboardCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.sectionHeaderBg,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'GYM ESSENTIALS',
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 16,
                          color: AppColors.warningYellow,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'CART ($_cartCount)',
                          style: const TextStyle(
                            color: AppColors.warningYellow,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: _products.map((product) {
                        final productImg =
                            ImageUrlHelper.resolve(product.imagePath);
                        final isAdded = _recentlyAddedIds.contains(product.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: productImg != null
                                      ? CachedNetworkImage(
                                          imageUrl: productImg,
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) => Image.asset(
                                            'assets/images/welcome_hero.png',
                                            fit: BoxFit.cover,
                                          ),
                                          errorWidget: (_, __, ___) =>
                                              Image.asset(
                                            'assets/images/welcome_hero.png',
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Image.asset(
                                          'assets/images/welcome_hero.png',
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        color: AppColors.textMain,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      AppDateUtils.formatINR(
                                        product.price.toInt(),
                                        decimals: 0,
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.warningYellow,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 102,
                                height: 32,
                                child: ElevatedButton(
                                  onPressed: (product.stock > 0 && !isAdded)
                                      ? () => _addToCart(product)
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryBlue,
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    product.stock <= 0
                                        ? 'OUT OF STOCK'
                                        : (isAdded ? 'ADDED ✓' : 'ADD TO CART'),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (_cartCount > 0)
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: AppColors.cartSummaryBg,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL VALUE',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  AppDateUtils.formatINR(_cartTotal, decimals: 0),
                                  style: const TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: _proceedPayment,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.warningYellow,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.only(
                                    topRight: Radius.circular(16),
                                    bottomRight: Radius.circular(16),
                                  ),
                                ),
                              ),
                              child: const Text(
                                'PROCEED TO PAYMENT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Recent Payments Section
            _DashboardCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.sectionHeaderBg,
                    child: const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'RECENT PAYMENTS',
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'VIEW ALL',
                          style: TextStyle(
                            color: AppColors.warningYellow,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: invoices.isEmpty
                        ? const Text(
                            'No recent payment records.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          )
                        : Column(
                            children: invoices.map((inv) {
                              final isPaid =
                                  (inv.status ?? '').toLowerCase() == 'paid';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: AppColors.receiptTintBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.receipt_long,
                                        size: 20,
                                        color: AppColors.warningYellow,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Membership Fee',
                                            style: TextStyle(
                                              color: AppColors.textMain,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            AppDateUtils.formatToDDMMYYYY(
                                              inv.date,
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          AppDateUtils.formatINR(inv.amount),
                                          style: const TextStyle(
                                            color: AppColors.textMain,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isPaid
                                                ? AppColors.successGreen
                                                : AppColors.errorRed,
                                            borderRadius:
                                                const BorderRadius.only(
                                              topLeft: Radius.circular(16),
                                              bottomLeft: Radius.circular(16),
                                            ),
                                          ),
                                          child: Text(
                                            (inv.status ?? 'UNPAID')
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Account Security & Change Password Card
            _DashboardCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      color: AppColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account Security',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Update your login password',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      final activeSession = widget.session ??
                          UserSession(
                            userName: widget.initialMemberName,
                            userRole: 'member',
                            gymName: 'GymStack',
                            memberId: widget.memberId,
                          );
                      showChangePasswordDialog(context, session: activeSession);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Change Password',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _DashboardCard({
    required this.child,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
