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
          PageHero(
            eyebrow: 'People',
            title: 'Students',
            subtitle: 'Search, onboard and manage every learner.',
            action: FilledButton.icon(
              onPressed: () => _showAddStudent(),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onSubmitted: (_) => _reload(),
                  decoration: const InputDecoration(
                    hintText: 'Search name, email or admission no.',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton.filled(
                  onPressed: _reload,
                  icon: const Icon(Icons.tune_rounded, size: 20),
                  tooltip: 'Search',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      final name = student.name.isEmpty
                          ? student.email
                          : student.name;
                      return SoftCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () => _openDetail(student),
                        child: Row(
                          children: [
                            Avatar(name, radius: 23),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.bodyStrong.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (student.admissionNumber.isNotEmpty)
                                        student.admissionNumber,
                                      student.email,
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusChip.status(student.status),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.muted,
                            ),
                          ],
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
  final _admissionNumber = TextEditingController();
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
      if (_admissionNumber.text.trim().isNotEmpty)
        'admissionNumber': _admissionNumber.text.trim(),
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
    _admissionNumber.dispose();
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
                          _admissionNumber,
                          'Student ID',
                          Icons.badge_outlined,
                        ),
                        const SizedBox(height: 4),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Admission number on reports. Leave blank to generate one automatically.',
                            style: AppTextStyles.caption,
                          ),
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

class _EditStudentDialog extends StatefulWidget {
  const _EditStudentDialog({required this.repo, required this.student});

  final AdminRepository repo;
  final StudentDetail student;

  @override
  State<_EditStudentDialog> createState() => _EditStudentDialogState();
}

class _EditStudentDialogState extends State<_EditStudentDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.student.name);
  late final _admissionNumber = TextEditingController(
    text: widget.student.admissionNumber,
  );
  late final _phone = TextEditingController(text: widget.student.phone ?? '');
  late final _address = TextEditingController(text: widget.student.address ?? '');
  late final _parentName = TextEditingController(
    text: widget.student.parentName ?? '',
  );
  late final _parentPhone = TextEditingController(
    text: widget.student.parentPhone ?? '',
  );
  late final _emergencyContact = TextEditingController(
    text: widget.student.emergencyContact ?? '',
  );
  String? _gender;
  String? _dateOfBirth;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _gender = widget.student.gender;
    _dateOfBirth = widget.student.dateOfBirth?.split('T').first;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = <String, dynamic>{
      'fullName': _name.text.trim(),
      if (_admissionNumber.text.trim().isNotEmpty)
        'admissionNumber': _admissionNumber.text.trim(),
      'phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'parentName': _parentName.text.trim(),
      'parentPhone': _parentPhone.text.trim(),
      'emergencyContact': _emergencyContact.text.trim(),
      if (_gender != null) 'gender': _gender,
      if (_dateOfBirth != null) 'dateOfBirth': _dateOfBirth,
    }..removeWhere((key, value) => value is String && value.isEmpty);
    try {
      await widget.repo.updateStudent(widget.student.id, payload);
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
    _admissionNumber.dispose();
    _phone.dispose();
    _address.dispose();
    _parentName.dispose();
    _parentPhone.dispose();
    _emergencyContact.dispose();
    super.dispose();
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
                        'Edit student',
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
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
                          _admissionNumber,
                          'Student ID',
                          Icons.badge_outlined,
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
                        InkWell(
                          onTap: () async {
                            final now = DateTime.now();
                            final initial = DateTime.tryParse(
                              _dateOfBirth ?? '',
                            );
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initial ?? DateTime(now.year - 17),
                              firstDate: DateTime(1990),
                              lastDate: now,
                            );
                            if (picked != null && mounted) {
                              setState(
                                () => _dateOfBirth = picked
                                    .toIso8601String()
                                    .split('T')
                                    .first,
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
                                color: _dateOfBirth == null
                                    ? AppColors.muted
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _field(
                          _address,
                          'Address',
                          Icons.location_on_outlined,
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
                        const SizedBox(height: 12),
                        _field(
                          _emergencyContact,
                          'Emergency contact',
                          Icons.health_and_safety_outlined,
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
                            : const Text('Save changes'),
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

  Future<void> _showEdit(StudentDetail student) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditStudentDialog(repo: widget.repo, student: student),
    );
    if (saved == true && mounted) {
      widget.onChanged();
      _load();
    }
  }

  Future<void> _changeStatus(StudentDetail student, String status) async {
    const labels = {
      'ACTIVE': 'Active',
      'ON_HOLD': 'On hold',
      'DISCONTINUED': 'Discontinued',
    };
    final confirmed = await _confirm(
      'Mark ${labels[status] ?? status}?',
      status == 'ACTIVE'
          ? '${student.name} will be able to sign in again.'
          : '${student.name} will not be able to sign in until their status is changed again.',
    );
    if (!mounted || !confirmed) return;
    await _act(
      () => widget.repo.setStatus(student.id, status),
      'status',
    );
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
                      OutlinedButton.icon(
                        onPressed: _busy != null
                            ? null
                            : () => _showEdit(student),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      DropdownButton<String>(
                        hint: const Text('Change status'),
                        value: const ['ACTIVE', 'ON_HOLD', 'DISCONTINUED']
                                .contains(student.status)
                            ? student.status
                            : null,
                        items: const [
                          DropdownMenuItem(
                            value: 'ACTIVE',
                            child: Text('Active'),
                          ),
                          DropdownMenuItem(
                            value: 'ON_HOLD',
                            child: Text('On hold'),
                          ),
                          DropdownMenuItem(
                            value: 'DISCONTINUED',
                            child: Text('Discontinued'),
                          ),
                        ],
                        onChanged: _busy != null
                            ? null
                            : (value) {
                                if (value == null || value == student.status) {
                                  return;
                                }
                                _changeStatus(student, value);
                              },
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
