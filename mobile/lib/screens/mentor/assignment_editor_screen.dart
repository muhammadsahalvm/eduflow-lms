import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

/// Mentor assignment composer. The payload matches
/// `POST /api/mentor/assignments` exactly.
class AssignmentEditorScreen extends StatefulWidget {
  const AssignmentEditorScreen({super.key, required this.repo});

  final MentorRepository repo;

  @override
  State<AssignmentEditorScreen> createState() => _AssignmentEditorScreenState();
}

class _AssignmentEditorScreenState extends State<AssignmentEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _instructions = TextEditingController();
  final _maxMarks = TextEditingController(text: '100');

  Future<List<BatchRow>>? _batches;
  String? _batchId;
  DateTime? _dueDate;
  bool _lateAllowed = false;
  bool _saving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dueDate = DateTime(now.year, now.month, now.day + 1, 18);
    _reload();
  }

  void _reload() => setState(() => _batches = widget.repo.batches());

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _instructions.dispose();
    _maxMarks.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final initial = _dueDate ?? DateTime.now().add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _formError = null);
    if (!_form.currentState!.validate()) return;
    if (_batchId == null || _batchId!.isEmpty) {
      setState(
        () => _formError = 'Choose the batch this assignment belongs to.',
      );
      return;
    }
    if (_dueDate == null) {
      setState(() => _formError = 'Choose a due date and time.');
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.repo.createAssignment({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'instructions': _instructions.text.trim(),
        'maxMarks': int.tryParse(_maxMarks.text.trim()) ?? 100,
        'dueDate': _dueDate!.toIso8601String(),
        'lateSubmissionAllowed': _lateAllowed,
        'batchId': _batchId,
        'status': 'PUBLISHED',
      });
      if (!mounted) return;
      AppFeedback.success(context, 'Assignment published to the batch.');
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _formError = error.message);
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New assignment')),
      body: FutureBuilder<List<BatchRow>>(
        future: _batches,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Loading batches…');
          }
          if (snapshot.hasError) {
            return ErrorView(snapshot.error, onRetry: _reload);
          }
          final batches = snapshot.data ?? const <BatchRow>[];
          if (batches.isEmpty) {
            return const EmptyView(
              'No batches available',
              message: 'Ask an admin to assign a batch before publishing work.',
              icon: Icons.groups_outlined,
            );
          }
          _batchId ??= batches.first.id;
          return ScreenPadding(
            child: Form(
              key: _form,
              child: ListView(
                children: [
                  PageHero(
                    eyebrow: 'Mentor workspace',
                    title: 'Create assignment',
                    subtitle:
                        'Students in the selected batch get a notification.',
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _batchId,
                    decoration: const InputDecoration(labelText: 'Batch'),
                    items: [
                      for (final batch in batches)
                        DropdownMenuItem<String>(
                          value: batch.id,
                          child: Text(
                            '${batch.name} · ${batch.studentCount} students',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _batchId = value),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Choose a batch'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Title is required'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'What should students submit?',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _instructions,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Instructions',
                      hintText: 'Submission format, links, or reminders',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _maxMarks,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Max marks',
                          ),
                          validator: (value) {
                            final marks = int.tryParse(value?.trim() ?? '');
                            if (marks == null || marks < 1) {
                              return 'Enter 1 or more';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: _pickDueDate,
                    icon: const Icon(Icons.event_outlined),
                    label: Text(
                      'Due ${_dueDate == null ? 'not set' : Fmt.dateTime(_dueDate)}',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow late submission'),
                    subtitle: const Text(
                      'Students can submit after the due date.',
                    ),
                    value: _lateAllowed,
                    onChanged: (value) => setState(() => _lateAllowed = value),
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _formError!,
                      style: const TextStyle(
                        color: AppColors.negative,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Publish assignment',
                    busy: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
