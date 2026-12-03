import 'package:flutter/material.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';
import '../shared/batch_detail_screen.dart';

/// A dedicated batch destination for mentors. Tapping a batch now opens the
/// batch itself instead of silently landing on the students list.
class MentorBatchesScreen extends StatefulWidget {
  const MentorBatchesScreen({
    super.key,
    required this.repo,
    this.initialBatchId,
  });

  final MentorRepository repo;
  final String? initialBatchId;

  @override
  State<MentorBatchesScreen> createState() => _MentorBatchesScreenState();
}

class _MentorBatchesScreenState extends State<MentorBatchesScreen> {
  Future<List<BatchRow>>? _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.batches();
    if (widget.initialBatchId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openBatchById(widget.initialBatchId!);
      });
    }
  }

  void _reload() => setState(() {
      _future = widget.repo.batches();
    });

  Future<void> _openBatch(BatchRow batch) async {
    final changed = await Navigator.of(context).push<bool>(
      AppPageRoute(
        child: BatchDetailScreen(
          batch: batch,
          detail: () async {
            final detail = await widget.repo.batchDetail(batch.id);
            return detail.copyWith(
              mentorName: detail.mentorName ?? batch.mentorName,
            );
          },
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openBatchById(String id) async {
    final batches = await _future;
    if (!mounted || batches == null) return;
    final matches = batches.where((batch) => batch.id == id).toList();
    if (matches.isNotEmpty) await _openBatch(matches.first);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Batches')),
      body: FutureBuilder<List<BatchRow>>(
        future: _future,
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
              'No batches assigned',
              message: 'Ask an admin to assign you to a batch.',
              icon: Icons.groups_outlined,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ScreenPadding(
              child: ListView.separated(
                itemCount: batches.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final batch = batches[index];
                  return Card(
                    child: ListTile(
                      onTap: () => _openBatch(batch),
                      leading: const Icon(
                        Icons.groups_outlined,
                        color: AppColors.ink2,
                      ),
                      title: Text(
                        batch.name,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${batch.courseTitle} · ${batch.scheduleLabel}\n'
                        '${batch.studentCount} students',
                        maxLines: 2,
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right, size: 18),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
