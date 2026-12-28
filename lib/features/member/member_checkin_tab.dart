import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/location_service.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/models.dart';
import '../shared/widgets/status_alert_dialog.dart';
import 'member_attendance_calendar_screen.dart';

/// Exact Flutter replica of `tab_member_checkin.xml` and `MainActivity.showMemberCheckinTab()`.
class MemberCheckinTab extends StatefulWidget {
  final int memberId;
  final String userName;

  const MemberCheckinTab({
    super.key,
    required this.memberId,
    required this.userName,
  });

  /// Builds the exact base64 JSON QR payload expected by `CheckInController::verifyQr`.
  static String buildQrPayload({
    required int memberId,
    int? timestampSeconds,
  }) {
    final ts =
        timestampSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final rawJson = jsonEncode({'id': memberId, 'timestamp': ts});
    return base64Encode(utf8.encode(rawJson));
  }

  @override
  State<MemberCheckinTab> createState() => _MemberCheckinTabState();
}

class _MemberCheckinTabState extends State<MemberCheckinTab> {
  static const int _qrRefreshIntervalSeconds = 30;

  double _dueAmount = 0.0;
  String _daysRemainingText = 'Fetching validity...';
  Color _daysBadgeBg = AppColors.accentBlue;
  Color _daysBadgeText = AppColors.primaryBlueDark;
  String _endDateText = 'Connecting...';
  String _geoStatusText =
      "Verify your GPS location to mark today's check-in attendance.";
  bool _markingAttendance = false;
  bool _permissionPermanentlyDenied = false;
  List<MemberCheckInRecord> _checkIns = [];

  int _resolvedMemberId = 0;
  String _qrPayload = '';
  int _qrSecondsLeft = _qrRefreshIntervalSeconds;
  Timer? _qrTicker;

  @override
  void initState() {
    super.initState();
    _resolvedMemberId = widget.memberId;
    _regenerateQrPayload(resetTimer: false);
    _startQrTicker();
    _loadCheckinDetails();
  }

  @override
  void dispose() {
    _qrTicker?.cancel();
    super.dispose();
  }

  void _startQrTicker() {
    _qrTicker?.cancel();
    _qrTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_qrSecondsLeft <= 1) {
        _regenerateQrPayload(resetTimer: false);
      } else {
        setState(() => _qrSecondsLeft--);
      }
    });
  }

  void _regenerateQrPayload({bool resetTimer = true}) {
    final id = _resolvedMemberId > 0 ? _resolvedMemberId : widget.memberId;
    final nextPayload = MemberCheckinTab.buildQrPayload(memberId: id);
    if (!mounted) return;
    setState(() {
      _qrPayload = nextPayload;
      _qrSecondsLeft = _qrRefreshIntervalSeconds;
    });
    if (resetTimer) {
      _startQrTicker();
    }
  }

  Future<void> _markGeoAttendance() async {
    if (_markingAttendance) return;
    setState(() {
      _markingAttendance = true;
      _permissionPermanentlyDenied = false;
      _geoStatusText = 'Acquiring GPS location...';
    });

    try {
      final point = await LocationService.instance.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _geoStatusText =
            'Submitting GPS location (Lat: ${point.latitude.toStringAsFixed(4)}, Lng: ${point.longitude.toStringAsFixed(4)})...';
      });

      final targetMemberId = widget.memberId > 0 ? widget.memberId : 1;
      final res = await ApiService.instance.checkIn({
        'member_id': targetMemberId.toString(),
        'user_lat': point.latitude.toString(),
        'user_lng': point.longitude.toString(),
      });
      if (!mounted) return;

      final distStr = res.distanceMeters != null
          ? ' (Distance: ${res.distanceMeters}m)'
          : '';
      if (res.success) {
        setState(() {
          _geoStatusText = 'Checked-in successfully!$distStr';
        });
        await showStatusAlertDialog(
          context,
          title: 'Attendance Recorded',
          message:
              'Geo-fenced check-in successful! Your attendance has been logged.$distStr',
          isSuccess: true,
          fullScreen: true,
        );
        _loadCheckinDetails();
        try {
          await LocalNotificationService.instance.showAlertNotification(
            title: 'Attendance Marked',
            message:
                'Your check-in attendance was verified via GPS location!',
          );
        } catch (_) {
          // Non-fatal if notifications are unavailable on test/emulator environments.
        }
      } else {
        final displayMsg = (res.message != null && res.message!.isNotEmpty)
            ? res.message!
            : 'Geo-fenced check-in failed. Please ensure you are within gym premises.';
        setState(() {
          _geoStatusText = displayMsg;
        });
        await showStatusAlertDialog(
          context,
          title: 'Geo-Fence Denied',
          message: displayMsg,
          isSuccess: false,
          fullScreen: true,
        );
      }
    } on LocationServiceException catch (e) {
      if (!mounted) return;
      setState(() {
        _geoStatusText = e.message;
        _permissionPermanentlyDenied = e.permanentlyDenied;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      final err = ApiService.extractError(e, fallback: 'Check-in error.');
      setState(() {
        _geoStatusText = 'Connection error: $err';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Check-in error: $err')),
      );
    } finally {
      if (mounted) {
        setState(() => _markingAttendance = false);
      }
    }
  }

  Future<void> _loadCheckinDetails() async {
    _regenerateQrPayload();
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
      final resolvedId = member.id > 0 ? member.id : widget.memberId;

      setState(() {
        if (resolvedId != _resolvedMemberId) {
          _resolvedMemberId = resolvedId;
          _qrPayload = MemberCheckinTab.buildQrPayload(memberId: resolvedId);
          _qrSecondsLeft = _qrRefreshIntervalSeconds;
        }
        _dueAmount = dueAmt;
        _checkIns = profile.checkIns.isNotEmpty
            ? profile.checkIns
            : (member.checkIns ?? []);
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
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GPS Geo-Fencing Attendance',
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _geoStatusText,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed:
                          _markingAttendance ? null : _markGeoAttendance,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: _markingAttendance
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.location_on_outlined, size: 20),
                      label: Text(
                        _markingAttendance
                            ? 'Verifying Location...'
                            : 'Mark Attendance via GPS',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (_permissionPermanentlyDenied) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () =>
                            LocationService.instance.openAppSettings(),
                        child: const Text('Open App Settings'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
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
                    key: ValueKey(_qrPayload),
                    data: _qrPayload,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successSoftBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.successSoftBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync_rounded,
                          size: 14,
                          color: AppColors.successGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Refreshing QR in ${_qrSecondsLeft}s',
                          key: const Key('qr_countdown_text'),
                          style: const TextStyle(
                            color: AppColors.successGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('refresh_qr_btn'),
                        onPressed: () {
                          _regenerateQrPayload();
                          _loadCheckinDetails();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryBlue,
                          side: const BorderSide(color: AppColors.borderLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          'Refresh QR',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _qrPayload),
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('QR pass token copied to clipboard'),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textMuted,
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text(
                          'Copy Token',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
            const SizedBox(height: 20),
            MemberAttendanceCalendarCard(checkIns: _checkIns),
          ],
        ),
      ),
    );
  }
}
