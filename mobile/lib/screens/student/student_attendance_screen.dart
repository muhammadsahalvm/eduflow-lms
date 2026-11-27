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
  Future<AttendanceHistory>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() => _future = widget.repo.attendance());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AttendanceHistory>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView('${snapshot.error}', onRetry: _reload);
        }
        final history = snapshot.data!;
        return ScreenPadding(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Attendance overview',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${history.percent}%',
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 6),
                              child: Text(
                                'attendance rate',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ProgressLine(history.percent, height: 10),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _Count(
                              '${history.summary['PRESENT'] ?? 0}',
                              'present',
                              AppColors.success,
                              AppColors.successTint,
                            ),
                            _Count(
                              '${history.summary['LATE'] ?? 0}',
                              'late',
                              AppColors.warning,
                              AppColors.warningTint,
                            ),
                            _Count(
                              '${history.summary['ABSENT'] ?? 0}',
                              'absent',
                              AppColors.danger,
                              AppColors.dangerTint,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${history.total} classes recorded',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader('History'),
                if (history.records.isEmpty)
                  const EmptyView(
                    'No attendance records',
                    icon: Icons.calendar_month_outlined,
                  )
                else
                  Card(
                    child: Column(
                      children: history.records
                          .map(
                            (record) => ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.infoTint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.event_available_outlined,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                Fmt.date(record.date),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: record.remarks == null
                                  ? null
                                  : Text(record.remarks!),
                              trailing: StatusChip.status(record.status),
                            ),
                          )
                          .toList(),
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
  const _Count(this.value, this.label, this.color, this.tint);

  final String value;
  final String label;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: EdgeInsets.only(right: label == 'absent' ? 0 : 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}
