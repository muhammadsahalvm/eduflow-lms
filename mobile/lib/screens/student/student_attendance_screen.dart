import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/student_repository.dart';

class StudentAttendanceScreen extends StatefulWidget {
  const StudentAttendanceScreen({super.key, required this.repo});

  final StudentRepository repo;

  @override
  State<StudentAttendanceScreen> createState() =>
      _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen> {
  static const _pageSize = 6;
  Future<AttendanceHistory>? _future;
  int _visible = _pageSize;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _future = widget.repo.attendance();
    _visible = _pageSize;
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AttendanceHistory>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading attendance…');
        }
        if (snapshot.hasError) {
          return ErrorView(snapshot.error, onRetry: _reload);
        }
        final history = snapshot.data!;
        final records = history.records.take(_visible).toList();
        return ScreenPadding(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              children: [
                PageHero(
                  eyebrow: 'Student progress',
                  title: 'Attendance',
                  subtitle: '${history.total} classes recorded',
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${history.percent}%',
                              style: AppTextStyles.heading.copyWith(
                                fontSize: 38,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: Text(
                                'attendance rate',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ProgressLine(history.percent, height: 10),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            _Count(
                              '${history.summary['PRESENT'] ?? 0}',
                              'present',
                              AppColors.positive,
                            ),
                            _Count(
                              '${history.summary['LATE'] ?? 0}',
                              'late',
                              AppColors.ink2,
                            ),
                            _Count(
                              '${history.summary['ABSENT'] ?? 0}',
                              'absent',
                              AppColors.negative,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader('History'),
                Card(
                  child: history.records.isEmpty
                      ? const EmptyView(
                          'No attendance records',
                          message:
                              'Records will appear after your first class.',
                          icon: Icons.calendar_month_outlined,
                          compact: true,
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < records.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: const Icon(
                                    Icons.event_available_outlined,
                                    color: AppColors.ink2,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  Fmt.date(records[i].date),
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: records[i].remarks == null
                                    ? null
                                    : Text(records[i].remarks!),
                                trailing: StatusChip.status(records[i].status),
                              ),
                            ],
                          ],
                        ),
                ),
                if (history.records.length > _pageSize)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() {
                        _visible = _visible >= history.records.length
                            ? _pageSize
                            : (_visible + _pageSize).clamp(
                                _pageSize,
                                history.records.length,
                              );
                      }),
                      icon: Icon(
                        _visible >= history.records.length
                            ? Icons.expand_less
                            : Icons.expand_more,
                      ),
                      label: Text(
                        _visible >= history.records.length
                            ? 'Show less'
                            : 'View more',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: EdgeInsets.only(right: label == 'absent' ? 0 : 8),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Text(value, style: AppTextStyles.section.copyWith(color: color)),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    ),
  );
}
