import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/image_url_helper.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/models.dart';
import 'member_details_screen.dart';

/// Exact Flutter replica of `tab_members.xml` + `item_member_card.xml` + `MembersAdapter.kt`.
class MembersTab extends StatefulWidget {
  final VoidCallback onAddMemberTap;
  final void Function(String tabKey)? onNavigateTab;

  const MembersTab({
    super.key,
    required this.onAddMemberTap,
    this.onNavigateTab,
  });

  @override
  State<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<MembersTab> {
  final _searchController = TextEditingController();
  List<Member> _allMembers = [];
  StatsDetails? _stats;
  String _activeFilter = 'All';
  String _filterQuery = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final statsFuture = ApiService.instance
          .getDashboardStats()
          .then<DashboardStatsResponse?>((v) => v)
          .catchError((_) => null);
      final membersFuture = ApiService.instance.getAllMembers();

      final statsRes = await statsFuture;
      final members = await membersFuture;

      if (!mounted) return;
      setState(() {
        _stats = statsRes?.stats;
        _allMembers = members;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Members list error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  List<Member> get _filteredMembers {
    var list = _allMembers;
    if (_activeFilter == 'Active') {
      list = list.where((m) => m.status == 'Active').toList();
    } else if (_activeFilter == 'Expired') {
      list = list.where((m) => m.status == 'Expired').toList();
    }

    if (_filterQuery.isNotEmpty) {
      final q = _filterQuery.toLowerCase();
      list = list.where((m) {
        return m.name.toLowerCase().contains(q) ||
            (m.email?.toLowerCase().contains(q) ?? false) ||
            (m.memberId?.toLowerCase().contains(q) ?? false);
      }).toList();
    }
    return list;
  }

  Future<void> _sendWhatsAppMessage(Member member) async {
    final phone = member.mobile;
    if (WhatsAppHelper.normalizePhone(phone) == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Valid mobile number not found for this member.'),
          ),
        );
      }
      return;
    }

    final message =
        'Hi ${member.name}, greetings from GymStack! Reach out if you need any assistance with your membership.';
    final launched = await WhatsAppHelper.sendMessage(
      phone: phone,
      message: message,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open WhatsApp on this device.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMembers;
    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Bento Row
            Row(
              children: [
                Expanded(
                  child: _MembersStatCard(
                    title: 'TOTAL MEMBERS',
                    icon: Icons.groups,
                    value: '${_stats?.totalMembers ?? 0}',
                    subtext: '+12% vs last month',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MembersStatCard(
                    title: 'ACTIVE PASSES',
                    icon: Icons.star,
                    value: '${_stats?.activeMembers ?? 0}',
                    subtext: '73% conversion rate',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Expiring Soon Card
            Material(
              color: AppColors.welcomeSurfaceLowest,
              elevation: 2,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EXPIRING SOON',
                            style: TextStyle(
                              color: AppColors.welcomeTextMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_stats?.expiringMemberships ?? 0}',
                            style: const TextStyle(
                              color: AppColors.errorRed,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Requires follow-up',
                      style: TextStyle(
                        color: AppColors.errorRed,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Search Bar
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.welcomeSurfaceLowest,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x22000000)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _filterQuery = val.trim()),
                style: const TextStyle(
                  color: AppColors.welcomeTextMain,
                  fontSize: 13,
                ),
                decoration: const InputDecoration(
                  hintText: 'Search members by name, ID or email...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Filter Chips + Add Button Row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    color: AppColors.welcomeSurfaceLowest,
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentChip(
                            label: 'All',
                            selected: _activeFilter == 'All',
                            leftRounded: true,
                            onTap: () => setState(() => _activeFilter = 'All'),
                          ),
                        ),
                        Expanded(
                          child: _SegmentChip(
                            label: 'Active',
                            selected: _activeFilter == 'Active',
                            onTap: () =>
                                setState(() => _activeFilter = 'Active'),
                          ),
                        ),
                        Expanded(
                          child: _SegmentChip(
                            label: 'Expired',
                            selected: _activeFilter == 'Expired',
                            rightRounded: true,
                            onTap: () =>
                                setState(() => _activeFilter = 'Expired'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 100,
                  height: 38,
                  child: ElevatedButton(
                    onPressed: widget.onAddMemberTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      '+ ADD',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              ),
            ] else ...[
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'No members found.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final member = filtered[index];
                    return _MemberCard(
                      member: member,
                      onViewProfile: () async {
                        final selectedTab = await Navigator.of(context).push<String>(
                          MaterialPageRoute(
                            builder: (_) =>
                                MemberDetailsScreen(memberId: member.id),
                          ),
                        );
                        if (selectedTab != null && widget.onNavigateTab != null) {
                          widget.onNavigateTab!(selectedTab);
                          return;
                        }
                        _loadData();
                      },
                      onWhatsAppTap: () => _sendWhatsAppMessage(member),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MembersStatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String value;
  final String subtext;

  const _MembersStatCard({
    required this.title,
    required this.icon,
    required this.value,
    required this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.welcomeTextMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Icon(icon, size: 16, color: AppColors.welcomePrimary),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtext,
              style: const TextStyle(
                color: AppColors.welcomePrimary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool leftRounded;
  final bool rightRounded;
  final VoidCallback onTap;

  const _SegmentChip({
    required this.label,
    required this.selected,
    this.leftRounded = false,
    this.rightRounded = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: leftRounded ? const Radius.circular(16) : Radius.zero,
      bottomLeft: leftRounded ? const Radius.circular(16) : Radius.zero,
      topRight: rightRounded ? const Radius.circular(16) : Radius.zero,
      bottomRight: rightRounded ? const Radius.circular(16) : Radius.zero,
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryBlue
              : AppColors.welcomeSurfaceLowest,
          borderRadius: radius,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.mutedIconGrey,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final Member member;
  final VoidCallback onViewProfile;
  final VoidCallback onWhatsAppTap;

  const _MemberCard({
    required this.member,
    required this.onViewProfile,
    required this.onWhatsAppTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = member.status ?? 'Active';
    final Color chipBg;
    final Color chipText;
    final bool showDot;
    final String dateLabel;
    final String dateValue;

    if (status == 'Active') {
      chipBg = AppColors.badgeActiveBg;
      chipText = AppColors.badgeActiveText;
      showDot = true;
      dateLabel = 'JOINED';
      dateValue = 'Recent Member';
    } else if (status == 'Expired') {
      chipBg = AppColors.badgeExpiredBg;
      chipText = AppColors.errorRed;
      showDot = false;
      dateLabel = 'EXPIRED';
      dateValue = member.membershipEndDate ?? 'N/A';
    } else {
      chipBg = AppColors.badgeNeutralBg;
      chipText = AppColors.badgeNeutralText;
      showDot = false;
      dateLabel = 'PLAN END';
      dateValue = member.membershipEndDate ?? 'N/A';
    }

    final avatarUrl = ImageUrlHelper.resolve(member.imagePath);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.welcomeSurfaceLowest,
        elevation: 2,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 48,
                      height: 48,
                      color: AppColors.welcomeBg,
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          style: const TextStyle(
                            color: AppColors.welcomeTextMain,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Member ID: #GYM-${member.id}',
                          style: const TextStyle(
                            color: AppColors.welcomeTextMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showDot) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.successGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: chipText,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0x18000000)),
              ),
              _InfoLine(
                label: 'PLAN',
                value: member.membershipName ?? 'No Active Plan',
              ),
              const SizedBox(height: 6),
              _InfoLine(label: dateLabel, value: dateValue),
              const SizedBox(height: 6),
              const _InfoLine(label: 'LAST VISIT', value: 'Active Today'),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0x18000000)),
              ),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        onPressed: onViewProfile,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.welcomeSurfaceLowest,
                          foregroundColor: AppColors.welcomeTextMain,
                          side: const BorderSide(color: Color(0x33000000)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'VIEW PROFILE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: const Color(0xFFECFDF3),
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: onWhatsAppTap,
                      borderRadius: BorderRadius.circular(8),
                      child: Tooltip(
                        message: 'Send WhatsApp Message',
                        child: Container(
                          width: 38,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFA6F4C5),
                            ),
                          ),
                          child: const Icon(
                            Icons.chat_rounded,
                            size: 18,
                            color: Color(0xFF027A48),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.welcomeTextMuted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.welcomeTextMain,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
