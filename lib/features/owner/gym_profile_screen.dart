import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/image_url_helper.dart';

/// Gym Profile & Branding page opened by clicking the Gym Logo in the Side Menu.
/// Allows uploading a custom Gym Logo and updating Gym Brand Name, Owner/Admin Name,
/// Contact Telephone/Mobile, and Gym Center Address.
class GymProfileScreen extends StatefulWidget {
  final UserSession session;

  const GymProfileScreen({super.key, required this.session});

  @override
  State<GymProfileScreen> createState() => _GymProfileScreenState();
}

class _GymProfileScreenState extends State<GymProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _gymNameController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  bool _loading = true;
  bool _saving = false;
  String? _remoteLogoPath;
  XFile? _pickedLogoFile;

  @override
  void initState() {
    super.initState();
    _gymNameController = TextEditingController(text: widget.session.gymName);
    _ownerNameController = TextEditingController(text: widget.session.userName);
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _remoteLogoPath = widget.session.gymLogoUrl;
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    _gymNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile = await ApiService.instance.getUserProfile();
      if (!mounted) return;
      final gym = profile.gym;
      final user = profile.user;
      setState(() {
        if (gym != null) {
          if (gym.name.trim().isNotEmpty) {
            _gymNameController.text = gym.name.trim();
          }
          final owner = (user?.name ?? gym.ownerName ?? '').trim();
          if (owner.isNotEmpty) {
            _ownerNameController.text = owner;
          }
          _phoneController.text = (gym.phone ?? '').trim();
          _addressController.text = (gym.address ?? '').trim();
          if (gym.logo != null && gym.logo!.trim().isNotEmpty) {
            _remoteLogoPath = gym.logo!.trim();
          }
        } else if (user != null && user.name.trim().isNotEmpty) {
          _ownerNameController.text = user.name.trim();
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _pickLogo() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _pickedLogoFile = picked);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select logo image: $e')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_saving) return;

    setState(() => _saving = true);
    try {
      final res = await ApiService.instance.updateGymProfile(
        gymName: _gymNameController.text.trim(),
        ownerName: _ownerNameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        logoFilePath: _pickedLogoFile?.path,
      );

      final updatedGymName = (res.gym?.name.trim().isNotEmpty ?? false)
          ? res.gym!.name.trim()
          : _gymNameController.text.trim();
      final updatedOwnerName = (res.user?.name.trim().isNotEmpty ?? false)
          ? res.user!.name.trim()
          : _ownerNameController.text.trim();
      final updatedLogo = (res.gym?.logo?.trim().isNotEmpty ?? false)
          ? res.gym!.logo!.trim()
          : _remoteLogoPath;

      final updatedSession = widget.session.copyWith(
        gymName: updatedGymName,
        userName: updatedOwnerName,
        gymLogoUrl: updatedLogo,
      );
      await SessionService.instance.saveSession(updatedSession);

      if (!mounted) return;
      setState(() {
        _remoteLogoPath = updatedLogo;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gym Profile & Branding updated successfully!'),
          backgroundColor: Color(0xFF027A48),
        ),
      );
      Navigator.of(context).pop(updatedSession);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractError(
              e,
              fallback: 'Failed to save gym profile changes.',
            ),
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Widget _buildLogoPreview() {
    if (_pickedLogoFile != null) {
      return Image.file(
        File(_pickedLogoFile!.path),
        fit: BoxFit.contain,
      );
    }
    final url = ImageUrlHelper.resolveLogoUrl(_remoteLogoPath);
    if (url != null) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, __) => _fallbackLogo(),
        errorWidget: (_, __, ___) => _fallbackLogo(),
      );
    }
    return _fallbackLogo();
  }

  Widget _fallbackLogo() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.fitness_center_rounded,
          color: AppColors.welcomePrimaryContainer,
          size: 38,
        ),
        SizedBox(height: 4),
        Text(
          'No Logo',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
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
        title: const Text('Gym Profile & Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Fixed-size Logo Upload Card
              Material(
                color: AppColors.surfaceWhite,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      const Text(
                        'Gym Brand Logo',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Displayed before your Gym Name in the Top Header & Side Menu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: 112,
                        height: 112,
                        padding: const EdgeInsets.all(8),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFD0D5DD),
                            width: 1.5,
                          ),
                        ),
                        child: _buildLogoPreview(),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _pickLogo,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.welcomePrimaryContainer,
                          side: const BorderSide(
                            color: AppColors.welcomePrimaryContainer,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.upload_rounded, size: 18),
                        label: Text(
                          _pickedLogoFile != null || _remoteLogoPath != null
                              ? 'Change Gym Logo'
                              : 'Upload Gym Logo',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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

              // Gym Brand & Contact Details Card
              Material(
                color: AppColors.surfaceWhite,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Gym Brand Name',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _gymNameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Enter your Gym Brand Name',
                          prefixIcon: Icon(Icons.storefront_outlined, size: 20),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Gym Brand Name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Owner / Admin Name',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _ownerNameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Enter Owner or Admin Name',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Owner / Admin Name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Contact Telephone / Mobile',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Enter contact number',
                          prefixIcon: Icon(Icons.phone_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Gym Center Address',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _addressController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Enter gym center street, city & pincode',
                          prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _saving ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.welcomePrimaryContainer,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined, size: 18),
                          label: Text(
                            _saving ? 'Saving Changes...' : 'Save Gym Profile',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
