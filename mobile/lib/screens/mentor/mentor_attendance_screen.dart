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
    final present = _statuses.values.where((s) => s == 'PRESENT').length;
    final absent = _statuses.values.where((s) => s == 'ABSENT').length;
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHero(
            eyebrow: 'Daily register',
            title: 'Attendance',
            subtitle: 'Choose a batch and date, then set each status.',
            action: PillTag(
              '${_statuses.length} students',
              icon: Icons.people_alt_outlined,
            ),
          ),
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
              return SoftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _batchId,
                      decoration: const InputDecoration(
                        labelText: 'Batch',
                        prefixIcon: Icon(Icons.groups_outlined),
                        isDense: true,
                      ),
                      items: snapshot.data!
                          .map(
                            (batch) => DropdownMenuItem(
                              value: batch.id,
                              child: Text('${batch.name} · ${batch.code}'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _batchId = value);
                        _loadSheet();
                      },
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_outlined,
                              size: 19,
                              color: AppColors.accentDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                DateFormat(
                                  'EEEE, d MMM y',
                                ).format(_date),
                                style: AppTextStyles.bodyStrong.copyWith(
                                  fontSize: 13,
                                  color: AppColors.accentDark,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppColors.accentDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Students',
                  style: AppTextStyles.section,
                ),
              ),
              if (_statuses.isNotEmpty) ...[
                PillTag(
                  '$present present',
                  color: AppColors.positive,
                  tint: AppColors.positiveSoft,
                ),
                const SizedBox(width: 6),
                PillTag(
                  '$absent absent',
                  color: AppColors.negative,
                  tint: AppColors.negativeSoft,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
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
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: students.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final student = students[index];
                          return SoftCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                Avatar(student.name, radius: 19),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        student.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.bodyStrong
                                            .copyWith(fontSize: 13.5),
                                      ),
                                      Text(
                                        student.admissionNumber,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _StatusMenu(
                                  value:
                                      _statuses[student.id] ?? 'PRESENT',
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(
                                        () => _statuses[student.id] = value,
                                      );
                                    }
                                  },
                                ),
                              ],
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
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.negative,
                ),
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

class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String?> onChanged;

  static const _labels = {
    'PRESENT': ('Present', AppColors.positive, AppColors.positiveSoft),
    'ABSENT': ('Absent', AppColors.negative, AppColors.negativeSoft),
    'LATE': ('Late', AppColors.caution, AppColors.cautionSoft),
    'LEAVE': ('Leave', AppColors.chartBlue, AppColors.infoSoft),
  };

  @override
  Widget build(BuildContext context) {
    final item = _labels[value] ?? _labels['PRESENT']!;
    return PopupMenuButton<String>(
      initialValue: value,
      onSelected: onChanged,
      tooltip: 'Set status',
      itemBuilder: (context) => [
        for (final entry in statuses)
          PopupMenuItem(
            value: entry,
            child: Row(
              children: [
                Icon(
                  entry == value
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 17,
                  color: _labels[entry]!.$2,
                ),
                const SizedBox(width: 8),
                Text(_labels[entry]!.$1),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: item.$3,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.$1,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: item.$2,
              ),
            ),
            const SizedBox(width: 3),
            Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: item.$2),
          ],
        ),
      ),
    );
  }
}
