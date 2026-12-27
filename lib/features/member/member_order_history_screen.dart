import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/models.dart';

/// Full-screen Member Order History showing past Online Store purchases & requests.
class MemberOrderHistoryScreen extends StatefulWidget {
  final int memberId;
  final String memberName;

  const MemberOrderHistoryScreen({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  State<MemberOrderHistoryScreen> createState() =>
      _MemberOrderHistoryScreenState();
}

class _MemberOrderHistoryScreenState extends State<MemberOrderHistoryScreen> {
  static const List<String> _filters = [
    'All',
    'Pending',
    'Approved',
    'Delivered',
  ];

  List<MemberOrder> _orders = [];
  String _selectedStatus = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (widget.memberId <= 0) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final orders = await ApiService.instance.getMemberOrders(widget.memberId);
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order history error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  List<MemberOrder> get _filteredOrders {
    if (_selectedStatus == 'All') return _orders;
    return _orders
        .where((o) => o.status.toLowerCase() == _selectedStatus.toLowerCase())
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders = _filteredOrders;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Order History'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((status) {
                  final selected = _selectedStatus == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status),
                      selected: selected,
                      selectedColor: AppColors.welcomeTextMain,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.textMain,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedStatus = status),
                    ),
                  );
                }).toList(),
              ),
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
                    onRefresh: _loadOrders,
                    child: visibleOrders.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 90),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 46,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No orders found yet.',
                                      style: TextStyle(
                                        color: AppColors.textMain,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Purchases requested from the Online Store will appear here.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: visibleOrders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final o = visibleOrders[i];
                              final lower = o.status.toLowerCase();
                              final isDelivered =
                                  lower == 'delivered' || lower == 'approved';
                              final isRejected = lower == 'rejected';
                              final bg = isDelivered
                                  ? const Color(0xFFECFDF3)
                                  : (isRejected
                                      ? const Color(0xFFFEF3F2)
                                      : const Color(0xFFFFFAEB));
                              final fg = isDelivered
                                  ? const Color(0xFF027A48)
                                  : (isRejected
                                      ? const Color(0xFFB42318)
                                      : const Color(0xFFB54708));
                              final dateStr =
                                  AppDateUtils.formatToDDMMYYYY(o.createdAt);

                              return Material(
                                color: Colors.white,
                                elevation: 1,
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Order #${o.id}',
                                            style: const TextStyle(
                                              color: AppColors.welcomeTextMain,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: bg,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              o.status.toUpperCase(),
                                              style: TextStyle(
                                                color: fg,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        o.itemsSummary.isNotEmpty
                                            ? o.itemsSummary
                                            : 'Store purchase items',
                                        style: const TextStyle(
                                          color: Color(0xFF334155),
                                          fontSize: 13,
                                          height: 1.4,
                                        ),
                                      ),
                                      const Divider(height: 16),
                                      Row(
                                        children: [
                                          Text(
                                            'Placed: $dateStr',
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            AppDateUtils.formatINR(
                                              o.totalAmount,
                                              decimals: 0,
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.welcomeTextMain,
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
