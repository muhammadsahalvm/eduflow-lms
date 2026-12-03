import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/mentor_repository.dart';
import 'assignment_detail_screen.dart';
import 'assignment_editor_screen.dart';

class MentorTasksScreen extends StatefulWidget {
  const MentorTasksScreen({
    super.key,
    required this.repo,
    this.refreshToken = 0,
  });

  final MentorRepository repo;
  final int refreshToken;

  @override
  State<MentorTasksScreen> createState() => _MentorTasksScreenState();
}

class _MentorTasksScreenState extends State<MentorTasksScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Future<List<Assignment>>? _assignments;
  Future<List<Notice>>? _announcements;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _reload();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _assignments = widget.repo.assignments();
      _announcements = widget.repo.announcements();
    });
  }

  @override
  void didUpdateWidget(MentorTasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _reload();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: Column(
            children: [
              PageHero(
                eyebrow: 'Mentor toolkit',
                title: 'Tasks',
                subtitle: 'Publish work and keep your batches informed.',
              ),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.line),
                ),
                child: TabBar(
                  controller: _tabs,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.muted,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(height: 34, text: 'Assignments'),
                    Tab(height: 34, text: 'Announcements'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              Stack(
                children: [
                  FutureBuilder<List<Assignment>>(
                    future: _assignments,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LoadingView(
                          message: 'Loading assignments…',
                        );
                      }
                      if (snapshot.hasError) {
                        return ErrorView(snapshot.error, onRetry: _reload);
                      }
                      final assignments = snapshot.data ?? const <Assignment>[];
                      if (assignments.isEmpty) {
                        return EmptyView(
                          'No assignments yet',
                          message: 'Publish one for your batches.',
                          icon: Icons.assignment_outlined,
                          action: Padding(
                            padding: const EdgeInsets.only(bottom: 76),
                            child: FilledButton.icon(
                              onPressed: _newAssignment,
                              icon: const Icon(Icons.add),
                              label: const Text('New assignment'),
                            ),
                          ),
                        );
                      }
                      return RefreshIndicator(
                        color: AppColors.accent,
                        backgroundColor: AppColors.surface,
                        onRefresh: () async => _reload(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                          itemCount: assignments.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final assignment = assignments[index];
                            return SoftCard(
                              padding: const EdgeInsets.all(15),
                              onTap: () => _openAssignment(assignment),
                              child: Row(
                                children: [
                                  const IconBadge(
                                    icon: Icons.assignment_outlined,
                                    color: AppColors.chartBlue,
                                    tint: AppColors.infoSoft,
                                    size: 42,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          assignment.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.bodyStrong
                                              .copyWith(fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${assignment.batchName ?? 'Batch'} · '
                                          'due ${Fmt.date(assignment.dueDate)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.caption
                                              .copyWith(fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PillTag(
                                    '${assignment.submissionCount ?? 0}',
                                    icon: Icons.upload_file_outlined,
                                    color: AppColors.chartPurple,
                                    tint: const Color(0xFFF3E9FE),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  _fab(
                    icon: Icons.add,
                    label: 'New assignment',
                    heroTag: 'new-assignment',
                    onPressed: _newAssignment,
                  ),
                ],
              ),
              Stack(
                children: [
                  FutureBuilder<List<Notice>>(
                    future: _announcements,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LoadingView();
                      }
                      if (snapshot.hasError) {
                        return ErrorView(snapshot.error, onRetry: _reload);
                      }
                      if (snapshot.data!.isEmpty) {
                        return const EmptyView(
                          'No announcements yet',
                          message: 'Publish one for your batches.',
                          icon: Icons.campaign_outlined,
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
                        itemCount: snapshot.data!.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final notice = snapshot.data![index];
                          return SoftCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const IconBadge(
                                      icon: Icons.campaign_outlined,
                                      color: AppColors.accent,
                                      tint: AppColors.accentSoft,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Text(
                                        notice.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.bodyStrong
                                            .copyWith(fontSize: 14),
                                      ),
                                    ),
                                    Text(
                                      Fmt.relative(notice.createdAt),
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  notice.content,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.body.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.ink2,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                  _fab(
                    icon: Icons.campaign_outlined,
                    label: 'New announcement',
                    heroTag: 'new-announcement',
                    onPressed: _newAnnouncement,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fab({
    required IconData icon,
    required String label,
    required String heroTag,
    required VoidCallback onPressed,
  }) {
    return Positioned(
      right: 20,
      bottom: 16,
      child: FloatingActionButton(
        heroTag: heroTag,
        tooltip: label,
        elevation: 2,
        onPressed: onPressed,
        child: Icon(icon),
      ),
    );
  }

  Future<void> _openAssignment(Assignment assignment) async {
    await Navigator.of(context).push(
      AppPageRoute(
        child: AssignmentDetailScreen(
          repo: widget.repo,
          assignment: assignment,
        ),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _newAssignment() async {
    final saved = await Navigator.of(context).push<bool>(
      AppPageRoute(child: AssignmentEditorScreen(repo: widget.repo)),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _newAnnouncement() async {
    final title = TextEditingController();
    final content = TextEditingController();
    final form = GlobalKey<FormState>();
    var busy = false;
    var popped = false;
    bool? saved;
    try {
      saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('New announcement'),
            content: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: content,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Message'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        setDialogState(() => busy = true);
                        try {
                          await widget.repo.createAnnouncement(
                            title.text.trim(),
                            content.text.trim(),
                            'ALL',
                          );
                          popped = true;
                          if (context.mounted) Navigator.pop(context, true);
                        } on ApiException catch (error) {
                          if (context.mounted) {
                            AppFeedback.error(context, error);
                          }
                        } finally {
                          if (!popped && context.mounted) {
                            setDialogState(() => busy = false);
                          }
                        }
                      },
                child: busy ? _busyIndicator() : const Text('Publish'),
              ),
            ],
          ),
        ),
      );
    } finally {
      title.dispose();
      content.dispose();
    }
    if (saved != true || !mounted) return;
    _reload();
    AppFeedback.success(context, 'Announcement published.');
  }
}

Widget _busyIndicator() => const SizedBox(
  height: 18,
  width: 18,
  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentInk),
);
