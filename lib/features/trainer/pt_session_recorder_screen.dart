import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';

/// Full-screen PT Session Recorder used by both Trainer Portal and Owner Panel.
class PtSessionRecorderScreen extends StatefulWidget {
  final List<TrainerAssignedSub> assignedMembers;
  final int? initialSubId;
  final bool isTrainerPortal;
  final int? trainerId;

  const PtSessionRecorderScreen({
    super.key,
    required this.assignedMembers,
    this.initialSubId,
    this.isTrainerPortal = true,
    this.trainerId,
  });

  @override
  State<PtSessionRecorderScreen> createState() =>
      _PtSessionRecorderScreenState();
}

class _PtSessionRecorderScreenState extends State<PtSessionRecorderScreen> {
  int? _selectedSubId;
  DateTime _sessionDate = DateTime.now();
  String _status = 'COMPLETED';
  final _notesCtrl = TextEditingController();
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    if (widget.initialSubId != null) {
      _selectedSubId = widget.initialSubId;
    } else if (widget.assignedMembers.isNotEmpty) {
      _selectedSubId = widget.assignedMembers.first.id;
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _sessionDate,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() => _sessionDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_selectedSubId == null) {
      setState(() => _errorMsg = 'Please select an assigned member.');
      return;
    }
    final target = widget.assignedMembers.firstWhere(
      (m) => m.id == _selectedSubId,
      orElse: () => widget.assignedMembers.first,
    );

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_sessionDate);
      final notes = _notesCtrl.text.trim();
      final res = widget.isTrainerPortal
          ? await ApiService.instance.trainerRecordSession(
              memberId: target.memberId,
              memberMembershipId: target.id,
              sessionDate: dateStr,
              status: _status,
              notes: notes,
            )
          : await ApiService.instance.logPtSession(
              memberId: target.memberId,
              memberMembershipId: target.id,
              trainerId: widget.trainerId,
              sessionDate: dateStr,
              status: _status,
              notes: notes,
            );
      if (!mounted) return;
      if (res.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.message ?? 'PT Session recorded successfully!',
            ),
            backgroundColor: const Color(0xFF027A48),
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _saving = false;
          _errorMsg = res.message ?? 'Could not record PT session.';
        });
      }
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
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Record PT Session'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      value: _selectedSubId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Assigned Member & PT Plan *',
                      ),
                      items: widget.assignedMembers
                          .map(
                            (m) => DropdownMenuItem(
                              value: m.id,
                              child: Text(
                                '${m.memberName} (${m.remainingSessions ?? '-'} left)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedSubId = v),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Session Date *',
                          suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          DateFormat('dd MMM yyyy').format(_sessionDate),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.welcomeTextMain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Session Status',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.welcomeTextMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final opt in ['COMPLETED', 'MISSED', 'CANCELLED'])
                          ChoiceChip(
                            label: Text(opt),
                            selected: _status == opt,
                            selectedColor: opt == 'COMPLETED'
                                ? const Color(0xFF027A48)
                                : const Color(0xFFB42318),
                            labelStyle: TextStyle(
                              color: _status == opt
                                  ? Colors.white
                                  : AppColors.welcomeTextMain,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            onSelected: (_) => setState(() => _status = opt),
                          ),
                      ],
                    ),
                    if (_status == 'COMPLETED')
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Submitting COMPLETED will deduct 1 remaining session and sync to the Owner & Member Attendance Calendar.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF027A48),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notesCtrl,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Workout Notes (Optional)',
                        hintText: 'e.g. Chest & Triceps hypertrophy session',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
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
                    : const Icon(Icons.check_circle_outline),
                label: const Text(
                  'Submit PT Session',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
