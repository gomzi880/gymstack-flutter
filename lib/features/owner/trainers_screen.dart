import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../trainer/pt_session_recorder_screen.dart';
import 'member_details_screen.dart';

class TrainersScreen extends StatefulWidget {
  const TrainersScreen({super.key});

  @override
  State<TrainersScreen> createState() => _TrainersScreenState();
}

class _TrainersScreenState extends State<TrainersScreen> {
  List<TrainerProfile> _trainers = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadTrainers();
  }

  Future<void> _loadTrainers() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.instance.getTrainers();
      if (!mounted) return;
      setState(() {
        _trainers = list;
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

  Future<void> _openForm([TrainerProfile? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => TrainerFormScreen(existing: existing),
      ),
    );
    if (saved == true && mounted) {
      _loadTrainers();
    }
  }

  Future<void> _openProfile(TrainerProfile trainer) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TrainerProfileScreen(trainerId: trainer.id),
      ),
    );
    if (mounted) _loadTrainers();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final filtered = _trainers.where((t) {
      if (query.isEmpty) return true;
      return t.name.toLowerCase().contains(query) ||
          t.trainerCode.toLowerCase().contains(query) ||
          t.mobile.toLowerCase().contains(query) ||
          (t.shiftName ?? '').toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Trainers & PT Staff'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded),
            tooltip: 'Add Trainer',
            onPressed: () => _openForm(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.welcomeTextMain,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Trainer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search by name, TRN code, mobile, or shift...',
                prefixIcon: Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.welcomeTextMain,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadTrainers,
                    child: filtered.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 80),
                              Center(
                                child: Text(
                                  'No trainers added yet. Tap "Add Trainer".',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              final t = filtered[idx];
                              final photoUrl = ImageUrlHelper.resolve(
                                t.photoUrl,
                              );
                              final isActive =
                                  t.status.toUpperCase() == 'ACTIVE';
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _openProfile(t),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.borderLight,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 26,
                                        backgroundColor:
                                            const Color(0xFFF1F5F9),
                                        backgroundImage: photoUrl != null
                                            ? NetworkImage(photoUrl)
                                            : null,
                                        child: photoUrl == null
                                            ? Text(
                                                t.name.isNotEmpty
                                                    ? t.name[0].toUpperCase()
                                                    : 'T',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      AppColors.welcomeTextMain,
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    t.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: AppColors
                                                          .welcomeTextMain,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isActive
                                                        ? const Color(
                                                            0xFFECFDF3)
                                                        : const Color(
                                                            0xFFFEF3F2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    t.status,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: isActive
                                                          ? const Color(
                                                              0xFF027A48)
                                                          : const Color(
                                                              0xFFB42318),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${t.trainerCode} • ${t.shiftName ?? 'Morning'} (${t.shiftTiming ?? '-'})',
                                              style: const TextStyle(
                                                color: AppColors.textMuted,
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${t.assignedMembersCount} PT Members • ${t.activeSessionsLeft} Sessions • ${t.commissionPercent.toStringAsFixed(0)}% Comm',
                                              style: const TextStyle(
                                                color: Color(0xFF8A5A08),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: AppColors.welcomeTextMain,
                                        ),
                                        onPressed: () => _openForm(t),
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

class TrainerFormScreen extends StatefulWidget {
  final TrainerProfile? existing;

  const TrainerFormScreen({super.key, this.existing});

  @override
  State<TrainerFormScreen> createState() => _TrainerFormScreenState();
}

class _TrainerFormScreenState extends State<TrainerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _shiftTimingCtrl;
  late final TextEditingController _commCtrl;

  String _shiftName = 'Morning';
  String _status = 'ACTIVE';
  String? _pickedPhotoPath;
  bool _saving = false;
  String? _errorMsg;

  static const _shiftDefaults = {
    'Morning': '6:00 AM - 12:00 PM',
    'Afternoon': '12:00 PM - 5:00 PM',
    'Evening': '5:00 PM - 10:00 PM',
    'Full Day': '6:00 AM - 9:00 PM',
  };

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _ageCtrl = TextEditingController(text: e?.age != null ? '${e!.age}' : '');
    _expCtrl = TextEditingController(
      text: e?.experienceYears != null ? '${e!.experienceYears}' : '',
    );
    _mobileCtrl = TextEditingController(text: e?.mobile ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _passwordCtrl = TextEditingController();
    _shiftName = e?.shiftName?.isNotEmpty == true ? e!.shiftName! : 'Morning';
    _shiftTimingCtrl = TextEditingController(
      text: e?.shiftTiming?.isNotEmpty == true
          ? e!.shiftTiming!
          : (_shiftDefaults[_shiftName] ?? '6:00 AM - 12:00 PM'),
    );
    _commCtrl = TextEditingController(
      text: e != null ? e.commissionPercent.toStringAsFixed(0) : '20',
    );
    _status = e?.status ?? 'ACTIVE';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _expCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _shiftTimingCtrl.dispose();
    _commCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null && mounted) {
      setState(() => _pickedPhotoPath = picked.path);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final age = int.tryParse(_ageCtrl.text.trim());
      final exp = double.tryParse(_expCtrl.text.trim());
      final comm = double.tryParse(_commCtrl.text.trim()) ?? 0.0;

      if (widget.existing == null) {
        await ApiService.instance.createTrainer(
          name: _nameCtrl.text.trim(),
          age: age,
          experienceYears: exp,
          mobile: _mobileCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          shiftName: _shiftName,
          shiftTiming: _shiftTimingCtrl.text.trim(),
          commissionPercent: comm,
          status: _status,
          photoFilePath: _pickedPhotoPath,
        );
      } else {
        await ApiService.instance.updateTrainer(
          widget.existing!.id,
          name: _nameCtrl.text.trim(),
          age: age,
          experienceYears: exp,
          mobile: _mobileCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          shiftName: _shiftName,
          shiftTiming: _shiftTimingCtrl.text.trim(),
          commissionPercent: comm,
          status: _status,
          photoFilePath: _pickedPhotoPath,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = ApiService.extractError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingUrl =
        ImageUrlHelper.resolve(widget.existing?.photoUrl);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.existing == null
              ? 'Add New Trainer'
              : 'Edit Trainer (${widget.existing!.trainerCode})',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMsg != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECDCA)),
                  ),
                  child: Text(
                    _errorMsg!,
                    style: const TextStyle(color: Color(0xFFB42318)),
                  ),
                ),
              Material(
                color: Colors.white,
                elevation: 1,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickPhoto,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor: const Color(0xFFF1F5F9),
                              backgroundImage: _pickedPhotoPath != null
                                  ? FileImage(File(_pickedPhotoPath!))
                                  : (existingUrl != null
                                      ? NetworkImage(existingUrl)
                                          as ImageProvider
                                      : null),
                              child: (_pickedPhotoPath == null &&
                                      existingUrl == null)
                                  ? const Icon(
                                      Icons.camera_alt_outlined,
                                      color: AppColors.welcomeTextMain,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Profile Photo',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.welcomeTextMain,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Tap to upload trainer photo',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Full Name *'),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ageCtrl,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Age'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _expCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Experience (Yrs)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _mobileCtrl,
                        keyboardType: TextInputType.phone,
                        decoration:
                            const InputDecoration(labelText: 'Mobile Number *'),
                        validator: (v) =>
                            v == null || v.trim().length < 7 ? 'Invalid' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration:
                            const InputDecoration(labelText: 'Email Address'),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: _shiftDefaults.containsKey(_shiftName)
                            ? _shiftName
                            : 'Morning',
                        decoration:
                            const InputDecoration(labelText: 'Gym Shift'),
                        items: _shiftDefaults.keys
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _shiftName = v;
                              _shiftTimingCtrl.text =
                                  _shiftDefaults[v] ?? _shiftTimingCtrl.text;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _shiftTimingCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Shift Timing',
                          hintText: 'e.g. 6:00 AM - 12:00 PM',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _commCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Commission (%)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _status,
                              decoration:
                                  const InputDecoration(labelText: 'Status'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'ACTIVE', child: Text('ACTIVE')),
                                DropdownMenuItem(
                                    value: 'INACTIVE', child: Text('INACTIVE')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _status = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: widget.existing == null
                              ? 'Trainer App Password *'
                              : 'Reset Password (optional)',
                        ),
                        validator: (v) {
                          if (widget.existing == null &&
                              (v == null || v.trim().length < 4)) {
                            return 'Enter password (min 4 chars)';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.welcomeTextMain,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    widget.existing == null ? 'Create Trainer' : 'Save Trainer',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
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

class TrainerProfileScreen extends StatefulWidget {
  final int trainerId;

  const TrainerProfileScreen({super.key, required this.trainerId});

  @override
  State<TrainerProfileScreen> createState() => _TrainerProfileScreenState();
}

class _TrainerProfileScreenState extends State<TrainerProfileScreen> {
  TrainerDetailsResponse? _details;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getTrainerDetails(widget.trainerId);
      if (!mounted) return;
      setState(() {
        _details = res;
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

  Future<void> _openResetCredentials(TrainerProfile t) async {
    final mobCtrl = TextEditingController(text: t.mobile);
    final emailCtrl = TextEditingController(text: t.email ?? '');
    final passCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reset Login (${t.trainerCode})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: mobCtrl,
              decoration: const InputDecoration(labelText: 'Mobile'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password *'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && passCtrl.text.trim().length >= 4 && mounted) {
      try {
        await ApiService.instance.resetTrainerCredentials(
          t.id,
          mobile: mobCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          password: passCtrl.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Trainer login credentials updated!')),
          );
          _load();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ApiService.extractError(e))),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _details?.trainer;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(t?.name ?? 'Trainer Profile'),
        actions: [
          if (t != null)
            IconButton(
              icon: const Icon(Icons.key_rounded),
              tooltip: 'Reset Login Credentials',
              onPressed: () => _openResetCredentials(t),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child:
                  CircularProgressIndicator(color: AppColors.welcomeTextMain),
            )
          : t == null
              ? const Center(child: Text('Trainer not found'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundImage:
                                      ImageUrlHelper.resolve(
                                                  t.photoUrl) !=
                                              null
                                          ? NetworkImage(
                                              ImageUrlHelper.resolve(
                                                  t.photoUrl)!,
                                            )
                                          : null,
                                  child: ImageUrlHelper.resolve(
                                              t.photoUrl) ==
                                          null
                                      ? Text(t.name.isNotEmpty ? t.name[0] : 'T')
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.name,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.welcomeTextMain,
                                        ),
                                      ),
                                      Text(
                                        '${t.trainerCode} • ${t.shiftName ?? 'Morning'} (${t.shiftTiming ?? '-'})',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.phone_outlined,
                                      color: Color(0xFF027A48)),
                                  onPressed: () {
                                    launchUrl(Uri.parse('tel:${t.mobile}'));
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _KpiBadge(
                                  label: 'Assigned PT',
                                  value: '${t.assignedMembersCount}',
                                ),
                                _KpiBadge(
                                  label: 'Active Sessions',
                                  value: '${t.activeSessionsLeft}',
                                ),
                                _KpiBadge(
                                  label: 'Done This Month',
                                  value: '${t.completedSessionsMonth}',
                                ),
                                _KpiBadge(
                                  label:
                                      'Commission (${t.commissionPercent.toStringAsFixed(0)}%)',
                                  value: AppDateUtils.formatINR(
                                    t.commissionEarnings,
                                    decimals: 0,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'ASSIGNED PT MEMBERS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.welcomeTextMain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if ((_details?.ptSubscriptions ?? []).isEmpty)
                        const Text(
                          'No PT members assigned to this trainer yet.',
                          style: TextStyle(color: AppColors.textMuted),
                        )
                      else
                        ..._details!.ptSubscriptions.map((sub) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      if (sub.memberId > 0) {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => MemberDetailsScreen(
                                              memberId: sub.memberId,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sub.memberName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.welcomeTextMain,
                                          ),
                                        ),
                                        Text(
                                          '${sub.planName} • ${sub.remainingSessions ?? '-'} / ${sub.totalSessions ?? '-'} Sessions Left',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    final ok =
                                        await Navigator.of(context).push<bool>(
                                      MaterialPageRoute(
                                        fullscreenDialog: true,
                                        builder: (_) => PtSessionRecorderScreen(
                                          assignedMembers: [sub],
                                          initialSubId: sub.id,
                                          isTrainerPortal: false,
                                          trainerId: t.id,
                                        ),
                                      ),
                                    );
                                    if (ok == true && mounted) _load();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.warningYellow,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                  ),
                                  child: const Text(
                                    'Log Session',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

class _KpiBadge extends StatelessWidget {
  final String label;
  final String value;

  const _KpiBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.welcomeTextMain,
            ),
          ),
        ],
      ),
    );
  }
}
