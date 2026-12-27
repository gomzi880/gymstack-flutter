import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/models.dart';

/// Full-screen chronological Payment History page shared by Member & Owner panels.
class MemberPaymentHistoryScreen extends StatefulWidget {
  final String memberName;
  final List<Invoice>? invoices;
  final int? memberId;

  const MemberPaymentHistoryScreen({
    super.key,
    required this.memberName,
    this.invoices,
    this.memberId,
  });

  @override
  State<MemberPaymentHistoryScreen> createState() =>
      _MemberPaymentHistoryScreenState();
}

class _MemberPaymentHistoryScreenState
    extends State<MemberPaymentHistoryScreen> {
  List<Invoice> _invoices = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _invoices = List<Invoice>.from(widget.invoices ?? [])
      ..sort((a, b) => b.id.compareTo(a.id));
    if (widget.invoices == null &&
        widget.memberId != null &&
        widget.memberId! > 0) {
      _loadPayments();
    }
  }

  Future<void> _loadPayments() async {
    final id = widget.memberId;
    if (id == null || id <= 0) return;
    setState(() => _loading = true);
    try {
      final profile = await ApiService.instance.getMemberProfile(id);
      if (!mounted) return;
      final list = List<Invoice>.from(
        profile.invoices.isNotEmpty
            ? profile.invoices
            : (profile.member?.invoices ?? []),
      )..sort((a, b) => b.id.compareTo(a.id));
      setState(() {
        _invoices = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to load payment history: ${ApiService.extractError(e)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalBilled = _invoices.fold<double>(0.0, (s, i) => s + i.amount);
    final totalPaid = _invoices.fold<double>(0.0, (s, i) => s + i.paidAmount);
    final totalDue = _invoices.fold<double>(
      0.0,
      (s, i) => s + (i.balance > 0 ? i.balance : 0.0),
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Payment History • ${widget.memberName}'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: _PaymentSummaryPill(
                    label: 'Total Billed',
                    value: AppDateUtils.formatINR(totalBilled, decimals: 0),
                    fg: AppColors.welcomeTextMain,
                    bg: const Color(0xFFF1F5F9),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaymentSummaryPill(
                    label: 'Total Paid',
                    value: AppDateUtils.formatINR(totalPaid, decimals: 0),
                    fg: const Color(0xFF027A48),
                    bg: const Color(0xFFECFDF3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaymentSummaryPill(
                    label: 'Pending Due',
                    value: AppDateUtils.formatINR(totalDue, decimals: 0),
                    fg: totalDue > 0
                        ? const Color(0xFFB42318)
                        : const Color(0xFF027A48),
                    bg: totalDue > 0
                        ? const Color(0xFFFEF3F2)
                        : const Color(0xFFECFDF3),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadPayments,
                    child: _invoices.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 100),
                              Center(
                                child: Text(
                                  'No payment records found.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _invoices.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) =>
                                PaymentHistoryRowCard(invoice: _invoices[i]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Shared clean invoice row card usable on Member Dashboard, Owner Profile 360,
/// and the Full Payment History screen.
class PaymentHistoryRowCard extends StatelessWidget {
  final Invoice invoice;

  const PaymentHistoryRowCard({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    final statusRaw = (invoice.status ?? 'Paid').trim();
    final lower = statusRaw.toLowerCase();
    final isPaid = lower == 'paid';
    final isPartial = lower == 'partial';

    final badgeBg = isPaid
        ? const Color(0xFFECFDF3)
        : (isPartial ? const Color(0xFFFFFAEB) : const Color(0xFFFEF3F2));
    final badgeFg = isPaid
        ? const Color(0xFF027A48)
        : (isPartial ? const Color(0xFFB54708) : const Color(0xFFB42318));

    final modeLabel = (invoice.paymentMode?.trim().isNotEmpty ?? false)
        ? invoice.paymentMode!.trim()
        : 'Cash / Desk';
    final dateText = AppDateUtils.formatToDDMMYYYY(invoice.date);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isPaid
                  ? Icons.check_circle_outline_rounded
                  : Icons.receipt_long_outlined,
              size: 18,
              color: badgeFg,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#INV-${invoice.id} • $modeLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.welcomeTextMain,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Date: $dateText • Total ${AppDateUtils.formatINR(invoice.amount, decimals: 0)}',
                  style: const TextStyle(
                    color: AppColors.welcomeTextMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppDateUtils.formatINR(invoice.paidAmount, decimals: 0),
                style: const TextStyle(
                  color: AppColors.welcomeTextMain,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  invoice.balance > 0 && !isPaid
                      ? '$statusRaw (Due ${AppDateUtils.formatINR(invoice.balance, decimals: 0)})'
                      : statusRaw,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentSummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color fg;
  final Color bg;

  const _PaymentSummaryPill({
    required this.label,
    required this.value,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
