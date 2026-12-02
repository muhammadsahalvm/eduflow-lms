import 'package:flutter/material.dart';

import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../repos/notifications_repository.dart';

/// A bottom sheet rather than a full page: notifications are a quick check,
/// not a destination. Available wherever the signed-in user is in the app.
Future<void> showNotificationsSheet(
  BuildContext context, {
  required NotificationsRepository repo,
  required VoidCallback onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      side: BorderSide(color: AppColors.line),
    ),
    builder: (_) => _NotificationsSheet(repo: repo, onChanged: onChanged),
  );
}

class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet({required this.repo, required this.onChanged});

  final NotificationsRepository repo;
  final VoidCallback onChanged;

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  Future<List<Notice>>? _future;
  final Set<String> _busy = <String>{};
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
    _future = widget.repo.notifications();
  });

  Future<void> _markRead(Notice notice) async {
    if (notice.isRead || _busy.contains(notice.id)) return;
    setState(() => _busy.add(notice.id));
    try {
      await widget.repo.markNotificationRead(notice.id);
      if (!mounted) return;
      widget.onChanged();
      _reload();
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _busy.remove(notice.id));
    }
  }

  Future<void> _markAll() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await widget.repo.markAllNotificationsRead();
      if (!mounted) return;
      widget.onChanged();
      _reload();
      AppFeedback.success(context, 'All notifications marked as read.');
    } on Object catch (error) {
      if (mounted) AppFeedback.error(context, error);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Notifications', style: AppTextStyles.heading),
                  ),
                  TextButton(
                    onPressed: _markingAll ? null : _markAll,
                    child: Text(_markingAll ? 'Marking…' : 'Mark all read'),
                  ),
                  IconButton(
                    tooltip: 'Close notifications',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<Notice>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const InlineLoader(
                      message: 'Checking notifications…',
                    );
                  }
                  if (snapshot.hasError) {
                    return ErrorView(snapshot.error, onRetry: _reload);
                  }
                  final notices = snapshot.data ?? const <Notice>[];
                  if (notices.isEmpty) {
                    return const EmptyView(
                      'You are all caught up',
                      message: 'New assignment and class updates appear here.',
                      icon: Icons.notifications_none,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: notices.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final notice = notices[index];
                      final busy = _busy.contains(notice.id);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          notice.isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active_outlined,
                          color: notice.isRead
                              ? AppColors.muted
                              : AppColors.accent,
                        ),
                        title: Text(
                          notice.title,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: notice.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${notice.content}\n${Fmt.relative(notice.createdAt)}',
                          maxLines: 3,
                        ),
                        isThreeLine: true,
                        trailing: busy
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : notice.isRead
                            ? null
                            : const Icon(
                                Icons.circle,
                                size: 8,
                                color: AppColors.accent,
                              ),
                        onTap: notice.isRead || busy
                            ? null
                            : () => _markRead(notice),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
