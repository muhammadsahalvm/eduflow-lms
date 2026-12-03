import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/admin_repository.dart';

class AdminStudentsScreen extends StatefulWidget {
  const AdminStudentsScreen({super.key, required this.repo});

  final AdminRepository repo;

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  final _search = TextEditingController();
  Future<Paged<StudentRow>>? _future;
  List<BatchRow> _batches = const [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload({int page = 1}) async {
    setState(
      () => _future = widget.repo.students(
        search: _search.text.trim(),
        page: page,
      ),
    );
    try {
      final batches = await widget.repo.batches();
      if (!mounted) return;
      setState(() => _batches = batches);
    } on Object {
      // Batches are optional for the add form.
    }
  }

  Future<void> _openDetail(StudentRow row) async {
    showDialog(
      context: context,
      builder: (_) => _StudentDetailDialog(
        repo: widget.repo,
        studentId: row.id,
        batches: _batches,
        onChanged: _reload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onSubmitted: (_) => _reload(),
                  decoration: const InputDecoration(
                    hintText: 'Search name, email or admission no.',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _reload,
                icon: const Icon(Icons.search),
                tooltip: 'Search',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Student directory',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              FilledButton.icon(
                onPressed: () => _showAddStudent(),
                icon: const Icon(Icons.person_add_alt, size: 18),
                label: const Text('Add student'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<Paged<StudentRow>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView('${snapshot.error}', onRetry: _reload);
                }
                final students = snapshot.data!.items;
                if (students.isEmpty) {
                  return EmptyView(
                    'No students found',
                    message: 'Add a student to start their onboarding.',
                    icon: Icons.person_off_outlined,
                    action: FilledButton.icon(
                      onPressed: _showAddStudent,
                      icon: const Icon(Icons.add),
                      label: const Text('Add student'),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    itemCount: students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _openDetail(student),
                          leading: Avatar(student.name),
                          title: Text(
                            student.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${student.admissionNumber}, ${student.email}',
                          ),
                          trailing: StatusChip.status(student.status),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddStudent() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AddStudentDialog(repo: widget.repo, batches: _batches),
    );
    if (saved == true && mounted) _reload();
  }
}

class _AddStudentDialog extends StatefulWidget {
  const _AddStudentDialog({required this.repo, required this.batches});

  final AdminRepository repo;
  final List<BatchRow> batches;

  @override
  State<_AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<_AddStudentDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _parentName = TextEditingController();
  final _parentPhone = TextEditingController();
  String? _gender;
  String? _batchId;
  String? _dateOfBirth;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'fullName': _name.text.trim(),
      'email': _email.text.trim(),
      if (_password.text.isNotEmpty) 'password': _password.text,
      'phone': _phone.text.trim(),
      'parentName': _parentName.text.trim(),
      'parentPhone': _parentPhone.text.trim(),
      if (_gender != null) 'gender': _gender,
      if (_batchId != null) 'batchId': _batchId,
      if (_dateOfBirth != null) 'dateOfBirth': _dateOfBirth,
    }..removeWhere((key, value) => value is String && value.isEmpty);
    // The API requires a password or a phone number.
    if (_password.text.isEmpty && _phone.text.trim().isEmpty) {
      payload['phone'] = _email.text.trim();
    }
    try {
      await widget.repo.createStudent(payload);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _parentName.dispose();
    _parentPhone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Add a new student',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: const Text(
                  'The student can sign in immediately with the email and password you set here.',
                  style: AppTextStyles.caption,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Form(
                    key: _form,
                    child: Column(
                      children: [
                        _field(
                          _name,
                          'Full name',
                          Icons.person_outline,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _email,
                          'Email',
                          Icons.mail_outline,
                          validator: (v) {
                            if (v == null || !v.contains('@')) {
                              return 'Enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _password,
                          'Password (optional)',
                          Icons.lock_outline,
                        ),
                        const SizedBox(height: 4),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Leave blank to use the phone number as the initial password.',
                            style: AppTextStyles.caption,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _field(_phone, 'Phone number', Icons.phone_outlined),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _gender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            prefixIcon: Icon(Icons.wc_outlined),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'MALE',
                              child: Text('Male'),
                            ),
                            DropdownMenuItem(
                              value: 'FEMALE',
                              child: Text('Female'),
                            ),
                            DropdownMenuItem(
                              value: 'OTHER',
                              child: Text('Other'),
                            ),
                          ],
                          onChanged: (value) => setState(() => _gender = value),
                        ),
                        const SizedBox(height: 12),
                        _dateField(),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _batchId,
                          decoration: const InputDecoration(
                            labelText: 'Batch (optional)',
                            prefixIcon: Icon(Icons.groups_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('No batch yet'),
                            ),
                            ...widget.batches.map(
                              (batch) => DropdownMenuItem(
                                value: batch.id,
                                child: Text('${batch.name}, ${batch.code}'),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _batchId = value),
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _parentName,
                          "Parent's name",
                          Icons.family_restroom_outlined,
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _parentPhone,
                          "Parent's phone",
                          Icons.contact_phone_outlined,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: AppColors.accentInk,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Create student'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }

  Widget _dateField() {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: DateTime(now.year - 17),
          firstDate: DateTime(1990),
          lastDate: now,
        );
        if (picked != null && mounted) {
          setState(
            () => _dateOfBirth = picked.toIso8601String().split('T').first,
          );
        }
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date of birth',
          prefixIcon: Icon(Icons.cake_outlined),
        ),
        child: Text(
          _dateOfBirth ?? 'Select date',
          style: TextStyle(
            color: _dateOfBirth == null ? AppColors.muted : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _StudentDetailDialog extends StatefulWidget {
  const _StudentDetailDialog({
    required this.repo,
    required this.studentId,
    required this.batches,
    required this.onChanged,
  });

  final AdminRepository repo;
  final String studentId;
  final List<BatchRow> batches;
  final VoidCallback onChanged;

  @override
  State<_StudentDetailDialog> createState() => _StudentDetailDialogState();
}

class _StudentDetailDialogState extends State<_StudentDetailDialog> {
  Future<StudentDetail>? _future;
  String? _busy;
  String? _selectedBatchId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (!mounted) return;
    setState(() {
      _future = widget.repo.student(widget.studentId);
    });
  }

  Future<bool> _confirm(String title, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _act(
    Future<void> Function() action,
    String label, {
    bool closeNestedDialog = false,
  }) async {
    if (!mounted) return;
    setState(() => _busy = label);
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      if (closeNestedDialog) Navigator.pop(context);
      widget.onChanged();
    } on ApiException catch (error) {
      if (!mounted) return;
      AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: FutureBuilder<StudentDetail>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (snapshot.hasError) {
              return ErrorView('${snapshot.error}', onRetry: _load);
            }
            final student = snapshot.data!;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
                  child: Row(
                    children: [
                      Avatar(student.name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              student.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${student.admissionNumber}, ${student.email}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            StatusChip.status(student.status),
                            Chip(label: Text(student.batchName ?? 'No batch')),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(
                                '${student.stats.courseProgress}%',
                                'course progress',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                '${student.stats.attendancePercent}%',
                                'attendance',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                '${student.stats.averageMarks}',
                                'average marks',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Details',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        InfoRow('Course', student.courseTitle),
                        InfoRow('Phone', student.phone),
                        InfoRow('Gender', student.gender),
                        InfoRow('Parent', student.parentName),
                        InfoRow('Parent phone', student.parentPhone),
                        InfoRow('Emergency', student.emergencyContact),
                        InfoRow(
                          'Submitted',
                          '${student.stats.assignmentsSubmitted} assignments',
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Recent attendance',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        ...student.attendance
                            .take(6)
                            .map(
                              (record) => ListTile(
                                dense: true,
                                title: Text(Fmt.date(record.date)),
                                trailing: StatusChip.status(record.status),
                              ),
                            ),
                        if (student.attendance.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No attendance records yet.',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _busy != null
                            ? null
                            : () async {
                                final activate = student.status != 'ACTIVE';
                                final confirmed = await _confirm(
                                  activate
                                      ? 'Activate student?'
                                      : 'Suspend student?',
                                  activate
                                      ? '${student.name} will be able to sign in again.'
                                      : '${student.name} will no longer be able to sign in.',
                                );
                                if (!mounted || !confirmed) return;
                                await _act(
                                  () => widget.repo.setStatus(
                                    student.id,
                                    activate ? 'ACTIVE' : 'SUSPENDED',
                                  ),
                                  'status',
                                );
                              },
                        child: Text(
                          _busy == 'status'
                              ? 'Saving…'
                              : (student.status == 'ACTIVE'
                                    ? 'Suspend'
                                    : 'Activate'),
                        ),
                      ),
                      DropdownButton<String>(
                        hint: const Text('Assign batch'),
                        value: _selectedBatchId,
                        items: widget.batches
                            .map(
                              (batch) => DropdownMenuItem(
                                value: batch.id,
                                child: Text(
                                  batch.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _busy != null
                            ? null
                            : (value) async {
                                if (value == null) return;
                                final confirmed = await _confirm(
                                  'Assign batch?',
                                  'Move ${student.name} to this batch?',
                                );
                                if (!mounted || !confirmed) return;
                                setState(() => _selectedBatchId = value);
                                await _act(
                                  () => widget.repo.assignBatch(
                                    student.id,
                                    value,
                                  ),
                                  'batch',
                                );
                              },
                      ),
                      OutlinedButton(
                        onPressed: _busy != null
                            ? null
                            : () => _showResetPassword(student),
                        child: const Text('Reset password'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showResetPassword(StudentDetail student) {
    final controller = TextEditingController();
    final form = GlobalKey<FormState>();
    var resetting = false;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          title: Text("Reset ${student.firstNameOrEmail}'s password"),
          content: Form(
            key: form,
            child: TextFormField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New password',
                helperText: 'Minimum 8 characters',
              ),
              validator: (value) => (value == null || value.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: (_busy == 'password' || resetting)
                  ? null
                  : () {
                      if (!form.currentState!.validate()) return;
                      setDialogState(() => resetting = true);
                      _act(
                        () => widget.repo.resetPassword(
                          student.id,
                          controller.text,
                        ),
                        'password',
                        closeNestedDialog: true,
                      ).then((_) {
                        if (builderContext.mounted) {
                          setDialogState(() => resetting = false);
                        }
                      });
                    },
              child: Text(resetting ? 'Resetting…' : 'Reset'),
            ),
          ],
        ),
      ),
    ).then((_) => controller.dispose());
  }
}

extension on StudentDetail {
  String get firstNameOrEmail => name.split(' ').first;
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.sm),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.ink),
        ),
      ],
    ),
  );
}
