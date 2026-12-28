import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';
import '../shared/widgets/status_alert_dialog.dart';

/// Owner Desk Attendance & QR Pass Verification screen.
/// Launched from the Top Header QR Scanner button or Quick Actions "Mark Attendance".
class OwnerAttendanceScreen extends StatefulWidget {
  const OwnerAttendanceScreen({super.key});

  @override
  State<OwnerAttendanceScreen> createState() => _OwnerAttendanceScreenState();
}

class _OwnerAttendanceScreenState extends State<OwnerAttendanceScreen> {
  final TextEditingController _qrPayloadCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();

  List<Member> _members = [];
  Set<int> _checkedInTodayIds = {};
  bool _loading = true;
  bool _verifyingQr = false;
  int? _markingMemberId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadAttendanceData();
  }

  @override
  void dispose() {
    _qrPayloadCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAttendanceData() async {
    setState(() => _loading = true);
    try {
      final members = await ApiService.instance.getAllMembers();
      final validMemberIds = members.map((m) => m.id).toSet();
      final checkedIds = <int>{};
      if (validMemberIds.isNotEmpty) {
        try {
          final todayLogs = await ApiService.instance.getTodayCheckIns();
          for (final entry in todayLogs) {
            final status = entry['status']?.toString().toLowerCase() ?? '';
            if (status == 'allowed') {
              final mid = (entry['member_id'] as num?)?.toInt();
              if (mid != null && validMemberIds.contains(mid)) {
                checkedIds.add(mid);
              }
            }
          }
        } catch (_) {
          // Check-in logs endpoint may return empty or require fresh data; fail softly.
        }
      }
      if (!mounted) return;
      setState(() {
        _members = members;
        _checkedInTodayIds = checkedIds;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.extractError(e))),
      );
    }
  }

  Future<void> _openCameraScanner() async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _QrCameraScannerPage()),
    );
    if (scannedCode != null && scannedCode.trim().isNotEmpty && mounted) {
      _qrPayloadCtrl.text = scannedCode.trim();
      await _verifyQrCode(scannedCode.trim());
    }
  }

  Future<void> _verifyQrCode([String? overridePayload]) async {
    final code = (overridePayload ?? _qrPayloadCtrl.text).trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please scan or paste a Member QR code payload.')),
      );
      return;
    }

    setState(() => _verifyingQr = true);
    try {
      final res = await ApiService.instance.verifyQrCheckIn(code);
      if (!mounted) return;
      setState(() => _verifyingQr = false);
      await showStatusAlertDialog(
        context,
        title: res.success ? 'QR Check-In Allowed' : 'Check-In Denied',
        message: res.message ??
            (res.success ? 'Attendance verified successfully.' : 'Invalid or expired QR code.'),
        isSuccess: res.success,
        fullScreen: true,
      );
      if (res.success) {
        _qrPayloadCtrl.clear();
        _loadAttendanceData();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _verifyingQr = false);
      await showStatusAlertDialog(
        context,
        title: 'Verification Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
        fullScreen: true,
      );
    }
  }

  Future<void> _markDeskCheckIn(Member member) async {
    if (_markingMemberId != null) return;
    setState(() => _markingMemberId = member.id);
    try {
      final res = await ApiService.instance.markMemberAttendance(member.id);
      if (!mounted) return;
      setState(() {
        _markingMemberId = null;
        if (res.success) {
          _checkedInTodayIds.add(member.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.success
                ? '${member.name} marked present for today!'
                : (res.message ?? 'Could not record attendance.'),
          ),
          backgroundColor:
              res.success ? AppColors.successGreen : AppColors.errorRed,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _markingMemberId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.extractError(e)),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = _members.where((m) {
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          (m.mobile ?? '').toLowerCase().contains(q) ||
          (m.memberId ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('QR & Desk Attendance'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadAttendanceData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // QR Verification Card
            Material(
              color: AppColors.surfaceWhite,
              elevation: 1,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.primaryBlue,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Verify Member QR Check-In Pass',
                            style: TextStyle(
                              color: AppColors.textMain,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Scan the member's dynamic QR code with your camera, or paste the QR token below.",
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        key: const Key('open_camera_qr_scanner_btn'),
                        onPressed: _verifyingQr ? null : _openCameraScanner,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.successGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                        label: const Text(
                          'Scan Member QR with Camera',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _qrPayloadCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Or paste QR pass payload...',
                        prefixIcon: Icon(Icons.qr_code_2, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: _verifyingQr ? null : () => _verifyQrCode(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: _verifyingQr
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_outlined, size: 18),
                        label: Text(
                          _verifyingQr ? 'Verifying...' : 'Verify QR & Check In',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Quick Desk Attendance Card
            Material(
              color: AppColors.surfaceWhite,
              elevation: 1,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Quick Desk Check-In',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successSoftBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_checkedInTodayIds.length} Today',
                            style: const TextStyle(
                              color: AppColors.successGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search member by name or phone...',
                        prefixIcon: Icon(Icons.search, size: 19),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      )
                    else if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No members found.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    else
                      ...filtered.map((m) {
                        final alreadyPresent = _checkedInTodayIds.contains(m.id);
                        final busy = _markingMemberId == m.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: alreadyPresent
                                  ? AppColors.successSoftBorder
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textMain,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      m.mobile ?? m.memberId ?? 'ID #${m.id}',
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: busy ? null : () => _markDeskCheckIn(m),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: alreadyPresent
                                      ? AppColors.successGreen
                                      : AppColors.primaryBlue,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: busy
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        alreadyPresent
                                            ? 'Present ✓'
                                            : 'Mark Attendance',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QrCameraScannerPage extends StatefulWidget {
  const _QrCameraScannerPage();

  @override
  State<_QrCameraScannerPage> createState() => _QrCameraScannerPageState();
}

class _QrCameraScannerPageState extends State<_QrCameraScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Scan Member QR Pass'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_rounded),
            tooltip: 'Toggle Flash',
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch_rounded),
            tooltip: 'Switch Camera',
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.warningYellow,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.72),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Align the member QR check-in pass inside the frame to mark attendance automatically.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
