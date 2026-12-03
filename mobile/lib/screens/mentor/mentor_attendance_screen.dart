import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';

const statuses = ['PRESENT', 'ABSENT', 'LATE', 'LEAVE'];

class MentorAttendanceScreen extends StatefulWidget {
  const MentorAttendanceScreen({super.key, required this.repo});

  final MentorRepository repo;

  @override
  State<MentorAttendanceScreen> createState() => _MentorAttendanceScreenState();
}

class _MentorAttendanceScreenState extends State<MentorAttendanceScreen> {
  Future<List<BatchRow>>? _batchesFuture;
  Future<AttendanceSheet>? _sheetFuture;
  String? _batchId;
  DateTime _date = DateTime.now();
  Map<String, String> _statuses = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    if (!mounted) return;
    final future = widget.repo.batches();
    setState(() {
      _batchesFuture = future;
    });
    try {
      final batches = await future;
      if (!mounted) return;
      if (batches.isEmpty) return;
      setState(() => _batchId = batches.first.id);
      await _loadSheet();
    } on Object {
      // Error is shown by the FutureBuilder.
    }
  }

  Future<void> _loadSheet() async {
    final batchId = _batchId;
    if (batchId == null || !mounted) return;
    final date = DateFormat('yyyy-MM-dd').format(_date);
    final future = widget.repo.attendanceSheet(batchId, date);
    setState(() {
      _error = null;
      _statuses = {};
      _sheetFuture = future;
    });
    try {
      final sheet = await future;
      if (!mounted) return;
      setState(() {
        _statuses = {
          for (final student in sheet.students)
            student.id: student.status ?? 'PRESENT',
        };
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() => _date = picked);
      await _loadSheet();
    }
  }

  void _markAllPresent() {
    if (_statuses.isEmpty) {
      AppFeedback.info(context, 'Load students before marking attendance.');
      return;
    }
    setState(() {
      _statuses = _statuses.map((key, value) => MapEntry(key, 'PRESENT'));
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final batchId = _batchId;
    if (batchId == null || _statuses.isEmpty) {
      if (mounted) {
        AppFeedback.info(context, 'Load students before saving attendance.');
      }
      return;
    }
    final statuses = Map<String, String>.from(_statuses);
    final date = DateFormat('yyyy-MM-dd').format(_date);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repo.markAttendance(batchId, date, statuses);
      if (!mounted) return;
      AppFeedback.success(context, 'Attendance saved.');
      await _loadSheet();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Mark attendance', style: AppTextStyles.heading),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Choose a batch and date, then set each student’s status.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<BatchRow>>(
            future: _batchesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return ErrorView('${snapshot.error}', onRetry: _loadBatches);
              }
              if (snapshot.data!.isEmpty) {
                return const EmptyView('No batches assigned to you');
              }
              return DropdownButtonFormField<String>(
                initialValue: _batchId,
                decoration: const InputDecoration(
                  labelText: 'Batch',
                  prefixIcon: Icon(Icons.groups_outlined),
                ),
                items: snapshot.data!
                    .map(
                      (batch) => DropdownMenuItem(
                        value: batch.id,
                        child: Text('${batch.name}, ${batch.code}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => _batchId = value);
                  _loadSheet();
                },
              );
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined),
            label: Text(DateFormat('EEEE, d MMM y').format(_date)),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Students', style: AppTextStyles.section),
              TextButton(
                onPressed: _markAllPresent,
                child: const Text('Mark all present'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _sheetFuture == null
                ? const EmptyView('Select a batch to load students')
                : FutureBuilder<AttendanceSheet>(
                    future: _sheetFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LoadingView();
                      }
                      if (snapshot.hasError) {
                        return ErrorView(
                          '${snapshot.error}',
                          onRetry: _loadSheet,
                        );
                      }
                      final students = snapshot.data!.students;
                      if (students.isEmpty) {
                        return const EmptyView('No students in this batch');
                      }
                      return ListView.separated(
                        itemCount: students.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Avatar(student.name, radius: 18),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          student.name,
                                          style: AppTextStyles.body.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          student.admissionNumber,
                                          style: AppTextStyles.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  DropdownButton<String>(
                                    value: _statuses[student.id] ?? 'PRESENT',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(
                                          () => _statuses[student.id] = value,
                                        );
                                      }
                                    },
                                    items: statuses
                                        .map(
                                          (status) => DropdownMenuItem(
                                            value: status,
                                            child: Text(status.toLowerCase()),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: AppTextStyles.caption.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      color: AppColors.accentInk,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _saving ? 'Saving…' : 'Save attendance (${_statuses.length})',
            ),
          ),
        ],
      ),
    );
  }
}
