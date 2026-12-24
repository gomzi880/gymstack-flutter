import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/whatsapp_helper.dart';

/// Customer Service & Feedback page accessible from Dashboard & Side Menu.
/// Sends a copy to support@gymstack.in and a confirmation reply to the owner/sender email.
class ContactSupportScreen extends StatefulWidget {
  final UserSession? session;

  const ContactSupportScreen({super.key, this.session});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  static const List<String> _categories = [
    'General Support',
    'Billing & Subscription',
    'Technical Issue',
    'Feature Feedback',
  ];

  String _selectedCategory = _categories.first;
  String _whatsappNumber = AppConstants.supportWhatsAppNumber;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _prefillUserDetails();
    _loadSupportConfig();
  }

  Future<void> _loadSupportConfig() async {
    final cfg = await ApiService.instance.getSupportConfig();
    if (!mounted) return;
    final num = cfg['whatsapp']?.trim();
    if (num != null &&
        num.isNotEmpty &&
        !num.toUpperCase().contains('X')) {
      setState(() => _whatsappNumber = num);
    }
  }

  Future<void> _openWhatsAppSupport() async {
    final cleanNumber = _whatsappNumber.trim();
    if (cleanNumber.isEmpty || cleanNumber.toUpperCase().contains('X')) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Configure Agent WhatsApp Number'),
          content: Text(
            'Current WhatsApp support number is a placeholder ($cleanNumber).\n\n'
            'Update SUPPORT_WHATSAPP_NUMBER in backend .env (or AppConstants.supportWhatsAppNumber) '
            'with your live agent WhatsApp number to enable instant 1-tap WhatsApp chat.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final senderName = _nameController.text.trim();
    final gymName = widget.session?.gymName.trim() ?? '';
    final msg = senderName.isNotEmpty
        ? 'Hello GymStack Support, I am $senderName${gymName.isNotEmpty ? ' ($gymName)' : ''}. I need help with GymStack.'
        : AppConstants.supportWhatsAppDefaultMessage;

    final launched = await WhatsAppHelper.sendMessage(
      phone: cleanNumber,
      message: msg,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open WhatsApp for $cleanNumber.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _prefillUserDetails() async {
    final session = widget.session;
    if (session != null && session.userName.trim().isNotEmpty) {
      _nameController.text = session.userName.trim();
    }
    if (session != null &&
        session.loginIdentifier != null &&
        session.loginIdentifier!.contains('@')) {
      _emailController.text = session.loginIdentifier!.trim();
    }

    if (session != null && !session.isMember && session.authToken != null) {
      try {
        final profile = await ApiService.instance.getUserProfile();
        if (!mounted) return;
        final ownerName = profile.user?.name ?? '';
        final ownerEmail = profile.user?.email ?? '';
        if (_nameController.text.trim().isEmpty && ownerName.isNotEmpty) {
          _nameController.text = ownerName;
        }
        if (_emailController.text.trim().isEmpty && ownerEmail.contains('@')) {
          _emailController.text = ownerEmail;
        }
      } catch (_) {
        // Keep form editable cleanly even if profile fetch fails.
      }
    } else if (session != null && session.isMember && session.memberId > 0) {
      try {
        final resp = await ApiService.instance.getMemberProfile(
          session.memberId,
        );
        if (!mounted) return;
        final member = resp.member;
        if (member != null) {
          if (_nameController.text.trim().isEmpty && member.name.isNotEmpty) {
            _nameController.text = member.name;
          }
          if (_emailController.text.trim().isEmpty &&
              member.email != null &&
              member.email!.contains('@')) {
            _emailController.text = member.email!;
          }
        }
      } catch (_) {
        // Ignore offline/network error when pre-filling.
      }
    }
  }

  Future<void> _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_submitting) return;

    setState(() => _submitting = true);
    try {
      final session = widget.session;
      final res = await ApiService.instance.submitSupportFeedback({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'category': _selectedCategory,
        'subject': _subjectController.text.trim(),
        'message': _messageController.text.trim(),
        if (session != null) 'role': session.userRole,
        if (session != null && session.memberId > 0)
          'member_id': session.memberId,
      });

      if (!mounted) return;
      setState(() => _submitting = false);

      if (!res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.message ?? 'Could not send message. Please try again.',
            ),
            backgroundColor: AppColors.errorRed,
          ),
        );
        return;
      }

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF027A48), size: 24),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Message Sent',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Text(
            res.message ??
                'Thank you! A copy has been sent to support@gymstack.in and a confirmation reply has been emailed.',
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.welcomePrimaryContainer,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 42),
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ApiService.extractError(
              e,
              fallback: 'Failed to submit support request.',
            ),
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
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
        title: const Text('Contact Customer Service'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Soft support header card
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
                      Icons.support_agent,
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
                          'Need Help? We Are Here',
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Messages are delivered to support@gymstack.in with an automatic confirmation reply to your email.',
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
            const SizedBox(height: 12),

            // Get Support on WhatsApp Card
            Material(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: _openWhatsAppSupport,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA6F4C5)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF027A48),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.chat_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Get Support on WhatsApp',
                              style: TextStyle(
                                color: Color(0xFF027A48),
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Chat directly with our support agent ($_whatsappNumber)',
                              style: const TextStyle(
                                color: Color(0xFF344054),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 18,
                        color: Color(0xFF027A48),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Form Card
            Material(
              color: AppColors.surfaceWhite,
              elevation: 1,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Your Name',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Enter your full name',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Email Address',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'owner@gym.com',
                          prefixIcon: Icon(Icons.email_outlined, size: 20),
                        ),
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter your email address';
                          }
                          final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                          if (!emailRegex.hasMatch(trimmed)) {
                            return 'Please enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Topic / Category',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.category_outlined, size: 20),
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c,
                                child: Text(c),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedCategory = v);
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Subject',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _subjectController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'How can we help you?',
                          prefixIcon: Icon(Icons.subject_outlined, size: 20),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter a subject';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Message / Feedback',
                        style: TextStyle(
                          color: AppColors.textMain,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _messageController,
                        minLines: 4,
                        maxLines: 7,
                        textInputAction: TextInputAction.newline,
                        decoration: const InputDecoration(
                          hintText:
                              'Describe your question, issue, or feedback in detail...',
                          alignLabelWithHint: true,
                        ),
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter your message';
                          }
                          if (trimmed.length < 5) {
                            return 'Please enter at least 5 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _submitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.welcomePrimaryContainer,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            _submitting
                                ? 'Sending...'
                                : 'Send to Customer Service',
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
            ),
          ],
        ),
      ),
    );
  }
}
