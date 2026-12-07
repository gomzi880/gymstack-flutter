import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';

/// Exact Flutter replica of `tab_member_checkin.xml` and `MainActivity.showMemberCheckinTab()`.
class MemberCheckinTab extends StatefulWidget {
  final int memberId;
  final String userName;

  const MemberCheckinTab({
    super.key,
    required this.memberId,
    required this.userName,
  });

  @override
  State<MemberCheckinTab> createState() => _MemberCheckinTabState();
}

class _MemberCheckinTabState extends State<MemberCheckinTab> {
  double _dueAmount = 0.0;
  String _daysRemainingText = 'Fetching validity...';
  Color _daysBadgeBg = AppColors.accentBlue;
  Color _daysBadgeText = AppColors.primaryBlueDark;
  String _endDateText = 'Connecting...';

  @override
  void initState() {
    super.initState();
    _loadCheckinDetails();
  }

  Future<void> _loadCheckinDetails() async {
    if (widget.memberId <= 0) return;
    try {
      // Use member-portal/profile first so it works cleanly for member sessions
      final profile =
          await ApiService.instance.getMemberProfile(widget.memberId);
      final member = profile.member;
      if (member == null || !mounted) return;

      final dueAmt = member.dueAmount ?? 0.0;
      final endDateStr = member.membershipEndDate;
      final diffDays = AppDateUtils.daysUntil(endDateStr);

      setState(() {
        _dueAmount = dueAmt;
        if (endDateStr != null && endDateStr.isNotEmpty) {
          _endDateText =
              'Valid until: ${AppDateUtils.formatToDDMMYYYY(endDateStr)}';
          if (diffDays != null) {
            if (diffDays > 0) {
              _daysRemainingText = '$diffDays days left';
              _daysBadgeBg = AppColors.primaryBlue;
              _daysBadgeText = Colors.white;
            } else if (diffDays == 0) {
              _daysRemainingText = 'Expires today';
              _daysBadgeBg = AppColors.warningYellow;
              _daysBadgeText = Colors.white;
            } else {
              _daysRemainingText = 'Expired';
              _daysBadgeBg = AppColors.errorRed;
              _daysBadgeText = Colors.white;
            }
          }
        } else {
          _endDateText = 'No active subscription plan';
          _daysRemainingText = 'Inactive';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _daysRemainingText = 'Active Account';
        _endDateText = 'Show Pass at Entry scanner';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadCheckinDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'My Check-in Pass',
              style: TextStyle(
                color: AppColors.textMain,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Show this QR code at the desk scanner to register entry',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
            if (_dueAmount > 0.0) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.dueAlertBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.dueAlertBorder,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 24,
                      color: AppColors.errorRed,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PENDING DUE PAYMENT',
                            style: TextStyle(
                              color: AppColors.errorRed,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.55,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'You have outstanding dues of ₹${_dueAmount.toStringAsFixed(2)}. Please clear them soon.',
                            style: const TextStyle(
                              color: AppColors.textMain,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderLight),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  QrImageView(
                    data: 'GS-MEMBER-${widget.userName}',
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Member Name: ${widget.userName}',
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: AppColors.borderLight),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Membership Validity',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        color: _daysBadgeBg,
                        child: Text(
                          _daysRemainingText,
                          style: TextStyle(
                            color: _daysBadgeText,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _endDateText,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
