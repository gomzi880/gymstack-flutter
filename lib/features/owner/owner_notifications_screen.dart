import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/models.dart';

/// Owner Alerts & Notifications screen showing Purchase Requests, Fee Dues,
/// Low Stock alerts, Mark Read / Dismiss All actions, and WhatsApp follow-up.
class OwnerNotificationsScreen extends StatefulWidget {
  const OwnerNotificationsScreen({super.key});

  @override
  State<OwnerNotificationsScreen> createState() =>
      _OwnerNotificationsScreenState();
}

class _OwnerNotificationsScreenState extends State<OwnerNotificationsScreen> {
  List<NotificationItem> _items = [];
  bool _loading = true;
  bool _includeRead = false;
  String _filterType = 'all';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final list = await ApiService.instance
          .getOwnerNotifications(includeRead: _includeRead);
      list.sort((a, b) {
        final aIsReq = a.type == 'product_request' ? 0 : 1;
        final bIsReq = b.type == 'product_request' ? 0 : 1;
        if (aIsReq != bIsReq) return aIsReq.compareTo(bIsReq);
        return b.id.compareTo(a.id);
      });
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final err = ApiService.extractError(
        e,
        fallback: 'Unable to load notifications.',
      );
      setState(() {
        _loading = false;
        _errorMessage = err;
      });
    }
  }

  Future<void> _markRead(NotificationItem item) async {
    final targetId = item.actionId;
    if (targetId.isEmpty) return;
    try {
      await ApiService.instance.markOwnerNotificationRead(targetId);
      if (!mounted) return;
      setState(() {
        if (!_includeRead) {
          _items.removeWhere((n) => n.actionId == targetId);
        } else {
          _items = _items
              .map(
                (n) => n.actionId == targetId
                    ? NotificationItem(
                        id: n.id,
                        rawId: n.rawId,
                        title: n.title,
                        message: n.message,
                        type: n.type,
                        isRead: true,
                        createdAt: n.createdAt,
                        member: n.member,
                      )
                    : n,
              )
              .toList();
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to mark read: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  Future<void> _dismissAll() async {
    setState(() => _loading = true);
    try {
      await ApiService.instance.dismissAllOwnerNotifications();
      await _loadNotifications();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dismiss failed: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  Future<void> _sendWhatsAppToMember(NotificationItem item) async {
    final mobile = item.member?.mobile;
    final name = item.member?.name ?? 'Member';
    final ok = await WhatsAppHelper.sendMessage(
      phone: mobile,
      message: 'Hi $name, regarding your notification: ${item.title}.',
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp unavailable or member mobile missing.'),
        ),
      );
    }
  }

  List<NotificationItem> get _filtered {
    if (_filterType == 'all') return _items;
    return _items.where((n) => n.type == _filterType).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Alerts & Notifications'),
        actions: [
          TextButton(
            onPressed: _items.isEmpty ? null : _dismissAll,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
            ),
            child: const Text(
              'Mark All Read',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surfaceWhite,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'All (${_items.length})',
                        selected: _filterType == 'all',
                        onTap: () => setState(() => _filterType = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label:
                            'Purchase Requests (${_items.where((n) => n.type == 'product_request').length})',
                        selected: _filterType == 'product_request',
                        onTap: () =>
                            setState(() => _filterType = 'product_request'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label:
                            'Fee Dues (${_items.where((n) => n.type == 'fee_due').length})',
                        selected: _filterType == 'fee_due',
                        onTap: () => setState(() => _filterType = 'fee_due'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label:
                            'Low Stock (${_items.where((n) => n.type == 'low_stock').length})',
                        selected: _filterType == 'low_stock',
                        onTap: () => setState(() => _filterType = 'low_stock'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text(
                      'Include read purchase alerts',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    const Spacer(),
                    Switch(
                      value: _includeRead,
                      onChanged: (v) {
                        setState(() => _includeRead = v);
                        _loadNotifications();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadNotifications,
                    child: _errorMessage != null
                        ? ListView(
                            children: [
                              const SizedBox(height: 100),
                              const Icon(
                                Icons.error_outline,
                                size: 48,
                                color: AppColors.errorRed,
                              ),
                              const SizedBox(height: 12),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Center(
                                child: ElevatedButton(
                                  onPressed: _loadNotifications,
                                  child: const Text('Retry'),
                                ),
                              ),
                            ],
                          )
                        : filtered.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Icon(
                                Icons.notifications_none_outlined,
                                size: 56,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(height: 12),
                              Center(
                                child: Text(
                                  'No alerts found right now.',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final n = filtered[index];
                              final isOrder = n.type == 'product_request';
                              final isStock = n.type == 'low_stock';
                              final badgeBg = isOrder
                                  ? const Color(0xFFECFDF3)
                                  : (isStock
                                      ? const Color(0xFFFFFBEB)
                                      : const Color(0xFFFEF3F2));
                              final badgeFg = isOrder
                                  ? const Color(0xFF027A48)
                                  : (isStock
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFFB42318));
                              final icon = isOrder
                                  ? Icons.shopping_bag_outlined
                                  : (isStock
                                      ? Icons.inventory_2_outlined
                                      : Icons.payments_outlined);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceWhite,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isOrder
                                        ? const Color(0xFFA6F4C5)
                                        : const Color(0xFFEAECF0),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: badgeBg,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Icon(
                                            icon,
                                            color: badgeFg,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                n.title,
                                                style: const TextStyle(
                                                  color: AppColors.textMain,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (n.createdAt != null &&
                                                  n.createdAt!.isNotEmpty)
                                                Text(
                                                  n.createdAt!,
                                                  style: const TextStyle(
                                                    color: AppColors.textMuted,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (n.isRead)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.badgeNeutralBg,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'READ',
                                              style: TextStyle(
                                                color: AppColors.textMuted,
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      n.message,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (n.member?.mobile != null &&
                                            n.member!.mobile!.trim().isNotEmpty)
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _sendWhatsAppToMember(n),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  const Color(0xFF027A48),
                                              side: const BorderSide(
                                                color: Color(0xFFA6F4C5),
                                              ),
                                              minimumSize: const Size(0, 34),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.chat_rounded,
                                              size: 15,
                                            ),
                                            label: const Text(
                                              'WhatsApp',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        if (!n.isRead && n.id > 0) ...[
                                          const SizedBox(width: 8),
                                          ElevatedButton(
                                            onPressed: () => _markRead(n),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.primaryBlue,
                                              foregroundColor: Colors.white,
                                              minimumSize: const Size(0, 34),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                              ),
                                            ),
                                            child: const Text(
                                              'Mark Read',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                selected ? AppColors.primaryBlue : const Color(0xFFEAECF0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textMain,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
