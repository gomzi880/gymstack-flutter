import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_service.dart';
import '../../../core/services/session_service.dart';
import '../../../core/utils/password_strength.dart';
import 'status_alert_dialog.dart';

/// Opens a full-screen Change Password page with previous password verification,
/// live password strength meter, and database persistence.
Future<void> showChangePasswordDialog(
  BuildContext context, {
  required UserSession session,
}) async {
  final resMessage = await Navigator.of(context).push<String>(
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => _ChangePasswordDialog(session: session),
    ),
  );

  if (resMessage != null && context.mounted) {
    await showStatusAlertDialog(
      context,
      title: 'Password Updated',
      message: resMessage,
      isSuccess: true,
      fullScreen: session.isMember,
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final UserSession session;

  const _ChangePasswordDialog({required this.session});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _previousController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePrevious = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _previousController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final previous = _previousController.text.trim();
    final next = _newController.text.trim();
    final confirm = _confirmController.text.trim();

    if (previous.isEmpty) {
      setState(() => _errorMessage = 'Please enter your previous password.');
      return;
    }
    if (next.length < 6) {
      setState(
        () => _errorMessage = 'New password must be at least 6 characters.',
      );
      return;
    }
    if (previous == next) {
      setState(
        () => _errorMessage =
            'New password must be different from previous password.',
      );
      return;
    }
    if (next != confirm) {
      setState(() => _errorMessage = 'Confirm password does not match.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final res = widget.session.isMember
          ? await ApiService.instance.changeMemberPassword(
              memberId: widget.session.memberId,
              currentPassword: previous,
              newPassword: next,
              confirmPassword: confirm,
            )
          : await ApiService.instance.changeOwnerPassword(
              currentPassword: previous,
              newPassword: next,
              confirmPassword: confirm,
            );

      if (!mounted) return;
      if (res.success) {
        Navigator.of(context).pop(
          res.message ?? 'Your password has been updated successfully.',
        );
      } else {
        setState(() {
          _submitting = false;
          _errorMessage =
              res.message ?? 'Unable to update password. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = ApiService.extractError(
          e,
          fallback: 'Connection error while saving password.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = evaluatePasswordStrength(_newController.text);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
        ),
        title: const Text('Change Password'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lock_reset,
                      color: AppColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Account Password Security',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.session.isMember
                              ? 'Verify previous password or DOB first'
                              : 'Verify your previous password to update',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _previousController,
                obscureText: _obscurePrevious,
                decoration: InputDecoration(
                  labelText: widget.session.isMember
                      ? 'Previous Password / DOB (YYYYMMDD)'
                      : 'Previous Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePrevious
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() => _obscurePrevious = !_obscurePrevious);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _newController,
                obscureText: _obscureNew,
                onChanged: (_) => setState(() => _errorMessage = null),
                decoration: InputDecoration(
                  labelText: 'New Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureNew ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() => _obscureNew = !_obscureNew);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Live Password Strength Meter
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: strength.progress,
                        minHeight: 7,
                        backgroundColor: AppColors.badgeNeutralBg,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          strength.color,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    strength.label,
                    style: TextStyle(
                      color: strength.score == 0
                          ? AppColors.textMuted
                          : strength.color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _StrengthChip(
                    label: '6+ chars',
                    met: strength.hasMinLength,
                  ),
                  _StrengthChip(
                    label: 'A-Z & a-z',
                    met: strength.hasMixedCase,
                  ),
                  _StrengthChip(
                    label: '0-9',
                    met: strength.hasDigit,
                  ),
                  _StrengthChip(
                    label: '!@#\$ symbol',
                    met: strength.hasSpecial,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() => _obscureConfirm = !_obscureConfirm);
                    },
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dueAlertBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.dueAlertBorder),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: AppColors.errorRed,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        side: const BorderSide(color: AppColors.borderLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: AppColors.textMain),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Update Password',
                              style: TextStyle(fontWeight: FontWeight.bold),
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

class _StrengthChip extends StatelessWidget {
  final String label;
  final bool met;

  const _StrengthChip({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: met ? AppColors.badgeActiveBg : AppColors.badgeNeutralBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 12,
            color: met ? AppColors.successGreen : AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: met ? AppColors.badgeActiveText : AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
