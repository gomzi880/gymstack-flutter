import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/status_alert_dialog.dart';
import 'member_details_screen.dart';

/// Exact Flutter replica of `PendingDuesActivity.kt`, `activity_pending_dues.xml`,
/// `PendingDuesAdapter.kt`, and `item_pending_due_card.xml`.
class PendingDuesScreen extends StatefulWidget {
  const PendingDuesScreen({super.key});

  @override
  State<PendingDuesScreen> createState() => _PendingDuesScreenState();
}

class _PendingDuesScreenState extends State<PendingDuesScreen> {
  static const List<String> _sortOptions = [
    'Sort by: Amount',
    'Sort by: Days Overdue',
    'Sort by: Name',
  ];

  final _searchController = TextEditingController();
  List<Member> _allDuesMembers = [];
  int _sortIndex = 0;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDuesData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDuesData() async {
    setState(() => _loading = true);
    try {
      final members = await ApiService.instance.getAllMembers();
      if (!mounted) return;
      setState(() {
        _allDuesMembers =
            members.where((m) => (m.dueAmount ?? 0.0) > 0.0).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${ApiService.extractError(e)}')),
      );
    }
  }

  List<Member> get _filteredAndSorted {
    final q = _query.trim().toLowerCase();
    var list = _allDuesMembers.where((member) {
      final nameMatch = member.name.toLowerCase().contains(q);
      final idMatch = (member.memberId ?? '').toLowerCase().contains(q);
      return nameMatch || idMatch;
    }).toList();

    switch (_sortIndex) {
      case 0:
        list.sort((a, b) => (b.dueAmount ?? 0.0).compareTo(a.dueAmount ?? 0.0));
        break;
      case 1:
        list.sort((a, b) => AppDateUtils.overdueSortWeight(a.membershipEndDate)
            .compareTo(AppDateUtils.overdueSortWeight(b.membershipEndDate)));
        break;
      case 2:
        list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }
    return list;
  }

  Future<void> _triggerReminder(Member member) async {
    final dueAmt = member.dueAmount ?? 0.0;
    try {
      await ApiService.instance.sendFeeReminder(member.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder dispatched successfully!')),
      );
      await LocalNotificationService.instance.showDueAlertNotification(
        title: 'Dues Reminder Dispatched',
        message:
            'Alert sent to ${member.name} for outstanding due of ₹${dueAmt.toStringAsFixed(2)}.',
      );
    } catch (_) {
      try {
        await ApiService.instance.sendAlert(member.id, {
          'title': 'Membership Fee Pending Due Alert',
          'message':
              'We noticed an outstanding balance of ₹${dueAmt.toStringAsFixed(2)} on your subscription. Please clear it soon.',
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alert notification sent to member dashboard!'),
          ),
        );
        await LocalNotificationService.instance.showDueAlertNotification(
          title: 'Dashboard Alert Dispatched',
          message:
              'Dashboard pop-up alert posted to ${member.name} for ₹${dueAmt.toStringAsFixed(2)}.',
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Network error: ${ApiService.extractError(e)}'),
          ),
        );
      }
    }
  }

  Future<void> _sendUpiReminder(Member member) async {
    final amt = member.dueAmount ?? 0.0;
    final formattedAmt = AppDateUtils.formatINR(amt, decimals: 0);
    final phone = member.mobile ?? member.phone;

    // 1. Trigger in-app & push reminder
    try {
      await ApiService.instance.sendAlert(member.id, {
        'title': 'Membership Fee Due ($formattedAmt)',
        'message':
            'Hi ${member.name}, your pending gym fee is $formattedAmt. Pay via UPI / GPay / Paytm or at the gym reception.',
      });
    } catch (_) {
      await _triggerReminder(member);
    }

    // 2. Also launch 1-tap WhatsApp UPI/GPay/Paytm payment reminder if phone exists
    if (phone != null && WhatsAppHelper.normalizePhone(phone) != null) {
      final msg =
          'Hi ${member.name}, your pending gym membership balance is $formattedAmt. You can pay via UPI / GPay / Paytm or Cash at the reception. Thank you!';
      if (!mounted) return;
      final launched = await WhatsAppHelper.sendMessage(
        phone: phone,
        message: msg,
      );
      if (launched) return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('UPI / GPay / Paytm reminder sent to ${member.name}!'),
        backgroundColor: AppColors.successGreen,
      ),
    );
  }

  Future<void> _markCashPaid(Member member) async {
    final amt = member.dueAmount ?? 0.0;
    if (amt <= 0) return;

    final formattedAmt = AppDateUtils.formatINR(amt, decimals: 0);
    String selectedMode = 'Cash';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text(
            'Collect Pending Due',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mark $formattedAmt as paid for ${member.name}?',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedMode,
                decoration: const InputDecoration(labelText: 'Payment Mode'),
                items: const [
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  DropdownMenuItem(
                    value: 'UPI / GPay / Paytm',
                    child: Text('UPI / GPay / Paytm'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedMode = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.successGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size(96, 40),
              ),
              child: const Text('Confirm Paid'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.collectBalance(
        member.id,
        amount: amt,
        paymentMode: selectedMode,
      );
      if (!mounted) return;
      await showStatusAlertDialog(
        context,
        title: res.success ? 'Payment Recorded' : 'Collection Failed',
        message: res.success
            ? '$formattedAmt ($selectedMode) recorded for ${member.name}.'
            : (res.message ?? 'Could not record payment.'),
        isSuccess: res.success,
      );
      _loadDuesData();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Collection Error',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  String _overdueLabel(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return 'No Due Date';
    final diff = AppDateUtils.daysUntil(dateStr);
    if (diff == null) {
      return 'Due Date: ${AppDateUtils.formatToDDMMYYYY(dateStr)}';
    }
    final overdueDays = -diff;
    if (overdueDays > 0) return '$overdueDays Days Overdue';
    if (overdueDays == 0) return 'Due Today';
    return 'Due in $diff Days';
  }

  @override
  Widget build(BuildContext context) {
    final totalSum =
        _allDuesMembers.fold<double>(0.0, (sum, m) => sum + (m.dueAmount ?? 0));
    final list = _filteredAndSorted;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Toolbar
            Container(
              height: 56,
              color: AppColors.surfaceWhite,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(16),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.arrow_back,
                        size: 24,
                        color: AppColors.textMain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Pending Payments',
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x14000000)),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadDuesData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      // Summary Card Block
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOTAL OUTSTANDING',
                              style: TextStyle(
                                color: Color(0xFFB0C4DE),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.55,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppDateUtils.formatINR(totalSum, decimals: 0),
                              style: const TextStyle(
                                color: AppColors.bottomNavActive,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'From ${_allDuesMembers.length} active memberships',
                              style: const TextStyle(
                                color: Color(0xFFE0E6ED),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Search & Sort Panel
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Container(
                                height: 48,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: AppColors.borderLight),
                                ),
                                alignment: Alignment.centerLeft,
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (v) => setState(() => _query = v),
                                  style: const TextStyle(
                                    color: AppColors.textMain,
                                    fontSize: 13,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'Search name or ID...',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: Container(
                                height: 48,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: AppColors.borderLight),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: _sortIndex,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      color: AppColors.textMain,
                                      fontSize: 12,
                                    ),
                                    items: List.generate(
                                      _sortOptions.length,
                                      (i) => DropdownMenuItem(
                                        value: i,
                                        child: Text(
                                          _sortOptions[i],
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _sortIndex = val);
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                          ),
                        )
                      else if (list.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Text(
                            'No pending payment records found',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final m = list[index];
                            final idStr = m.memberId ?? 'GS-${m.id}';
                            final planStr =
                                m.membershipName ?? 'No Active Plan';
                            final amt = m.dueAmount ?? 0.0;
                            final avatarUrl = ImageUrlHelper.resolve(m.imagePath);

                            return Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceWhite,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: AppColors.borderLight),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 48,
                                          height: 48,
                                          color: AppColors.accentBlue,
                                          child: avatarUrl != null
                                              ? CachedNetworkImage(
                                                  imageUrl: avatarUrl,
                                                  fit: BoxFit.cover,
                                                  placeholder: (_, __) =>
                                                      const Icon(
                                                    Icons.person,
                                                    color:
                                                        AppColors.primaryBlue,
                                                  ),
                                                  errorWidget: (_, __, ___) =>
                                                      const Icon(
                                                    Icons.person,
                                                    color:
                                                        AppColors.primaryBlue,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.person,
                                                  color: AppColors.primaryBlue,
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              m.name,
                                              style: const TextStyle(
                                                color: AppColors.textMain,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'ID: #$idStr | $planStr',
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
                                            AppDateUtils.formatINR(
                                              amt,
                                              decimals: 0,
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.errorRed,
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _overdueLabel(m.membershipEndDate),
                                            style: const TextStyle(
                                              color: AppColors.errorRed,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Divider(
                                      height: 1,
                                      color: AppColors.borderLight,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 38,
                                          child: OutlinedButton.icon(
                                            onPressed: () =>
                                                _sendUpiReminder(m),
                                            icon: const Icon(
                                              Icons.qr_code_2_rounded,
                                              size: 14,
                                            ),
                                            label: const Text(
                                              'UPI / GPay Remind',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  AppColors.primaryBlue,
                                              side: const BorderSide(
                                                color: AppColors.primaryBlue,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SizedBox(
                                          height: 38,
                                          child: ElevatedButton.icon(
                                            onPressed: () => _markCashPaid(m),
                                            icon: const Icon(
                                              Icons.payments_outlined,
                                              size: 14,
                                            ),
                                            label: const Text(
                                              'Mark Cash Paid',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.successGreen,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 34,
                                    child: TextButton(
                                      onPressed: () async {
                                        final tabKey =
                                            await Navigator.of(context)
                                                .push<String>(
                                          MaterialPageRoute(
                                            builder: (_) => MemberDetailsScreen(
                                              memberId: m.id,
                                            ),
                                          ),
                                        );
                                        if (tabKey != null && mounted) {
                                          Navigator.of(context).pop(tabKey);
                                        }
                                      },
                                      child: const Text(
                                        'View Member Profile →',
                                        style: TextStyle(
                                          color: AppColors.primaryBlue,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
