import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/location_service.dart';
import '../shared/widgets/status_alert_dialog.dart';

/// Dedicated screen for configuring the Gym's GPS Geo-Fence coordinates
/// and allowed member check-in radius, accessible from the Owner Side Menu.
class GymGeoFenceScreen extends StatefulWidget {
  final String gymName;

  const GymGeoFenceScreen({super.key, required this.gymName});

  @override
  State<GymGeoFenceScreen> createState() => _GymGeoFenceScreenState();
}

class _GymGeoFenceScreenState extends State<GymGeoFenceScreen> {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  final TextEditingController _radiusController =
      TextEditingController(text: '50');

  bool _loading = true;
  bool _capturingGeo = false;
  bool _savingGeo = false;
  String? _resolvedGymName;

  @override
  void initState() {
    super.initState();
    _resolvedGymName = widget.gymName;
    _loadCurrentSettings();
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentSettings() async {
    try {
      final profile = await ApiService.instance.getUserProfile();
      if (!mounted) return;
      final gym = profile.gym;
      if (gym != null) {
        if (gym.name.trim().isNotEmpty) {
          _resolvedGymName = gym.name.trim();
        }
        if (gym.latitude != null && gym.latitude!.trim().isNotEmpty) {
          _latController.text = gym.latitude!.trim();
        }
        if (gym.longitude != null && gym.longitude!.trim().isNotEmpty) {
          _lngController.text = gym.longitude!.trim();
        }
        if (gym.allowedRadius != null) {
          _radiusController.text = gym.allowedRadius.toString();
        }
      }
    } catch (_) {
      // Allow manual entry cleanly even if initial fetch fails.
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _captureGymLocation() async {
    if (_capturingGeo) return;
    setState(() => _capturingGeo = true);
    try {
      final point = await LocationService.instance.getCurrentLocation();
      if (!mounted) return;
      _latController.text = point.latitude.toString();
      _lngController.text = point.longitude.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS Location captured successfully!')),
      );
    } on LocationServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          action: e.permanentlyDenied
              ? SnackBarAction(
                  label: 'Settings',
                  onPressed: () => LocationService.instance.openAppSettings(),
                )
              : null,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _capturingGeo = false);
      }
    }
  }

  Future<void> _saveGymLocation() async {
    if (_savingGeo) return;
    final lat = _latController.text.trim();
    final lng = _lngController.text.trim();
    final radius = _radiusController.text.trim();

    if (lat.isEmpty || lng.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or capture Latitude and Longitude'),
        ),
      );
      return;
    }

    if (double.tryParse(lat) == null || double.tryParse(lng) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid numeric GPS coordinates'),
        ),
      );
      return;
    }

    setState(() => _savingGeo = true);
    try {
      final effectiveRadius = radius.isNotEmpty ? radius : '50';
      final response = await ApiService.instance.updateGym({
        'name': (_resolvedGymName != null && _resolvedGymName!.isNotEmpty)
            ? _resolvedGymName!
            : widget.gymName,
        'latitude': lat,
        'longitude': lng,
        'allowed_radius': effectiveRadius,
      });
      if (!mounted) return;
      if (response.success) {
        await showStatusAlertDialog(
          context,
          title: 'Geo-Fence Saved',
          message:
              'Gym location settings updated successfully! Allowed check-in radius: ${effectiveRadius}m',
          isSuccess: true,
        );
      } else {
        await showStatusAlertDialog(
          context,
          title: 'Update Failed',
          message: response.message ?? 'Failed to update location settings.',
          isSuccess: false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error saving settings: ${ApiService.extractError(e)}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingGeo = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Gym Geo-Fence Location'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFCF9F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEADFCD)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.welcomePrimaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Attendance Geo-Fence Setup',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Configure your gym GPS coordinates and allowed radius so members can mark attendance on-site.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(
                  color: AppColors.welcomePrimaryContainer,
                ),
              ),
            Material(
              color: AppColors.welcomeSurfaceLowest,
              elevation: 2,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gym Geo-Fence Location Settings',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Set your gym's GPS coordinates and allowed check-in radius.",
                      style: TextStyle(
                        color: AppColors.welcomeTextMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Latitude',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _latController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '28.6139',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                style: const TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Longitude',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _lngController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '77.2090',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                style: const TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Allowed Check-In Radius (Meters)',
                      style: TextStyle(
                        color: AppColors.welcomeTextMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _radiusController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '50',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed:
                                  _capturingGeo ? null : _captureGymLocation,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.welcomePrimary,
                                side: const BorderSide(
                                  color: AppColors.welcomePrimary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: _capturingGeo
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.my_location, size: 17),
                              label: const Text(
                                'Capture Location',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _savingGeo ? null : _saveGymLocation,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.welcomePrimaryContainer,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: _savingGeo
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Save Settings',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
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
          ],
        ),
      ),
    );
  }
}
