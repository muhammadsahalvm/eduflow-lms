import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/feedback.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final AuthUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _signingOut = false;

  @override
  Widget build(BuildContext context) {
    return ScreenPadding(
      child: ListView(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                Avatar(
                  widget.user.fullName,
                  imageUrl: widget.user.profileImage,
                  radius: 40,
                ),
                const SizedBox(height: 14),
                Text(widget.user.fullName, style: AppTextStyles.heading),
                Text(
                  widget.user.email,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                StatusChip(widget.user.role),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Account details'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  InfoRow('Role', _roleLabel(widget.user.role)),
                  InfoRow('Email', widget.user.email),
                  InfoRow('Phone', widget.user.phone),
                  InfoRow('Status', widget.user.status),
                  InfoRow('Student ID', widget.user.studentId),
                  InfoRow('Mentor ID', widget.user.mentorId),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Settings'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.lock_outline,
                    color: AppColors.primary,
                  ),
                  title: const Text('Change password'),
                  subtitle: const Text('Requires your current password'),
                  onTap: () => _showChangePassword(),
                ),
                if (!kReleaseMode) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.dns_outlined,
                      color: AppColors.secondary,
                    ),
                    title: const Text('Server URL'),
                    subtitle: Text(context.read<Session>().api.baseUrl),
                    onTap: () => _showServerDialog(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _signingOut ? null : _confirmSignOut,
            icon: const Icon(Icons.logout),
            label: Text(_signingOut ? 'Signing out…' : 'Sign out'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'EduFlow LMS, ${Fmt.date(DateTime.now())}',
              style: AppTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) => role == 'ADMIN'
      ? 'Administrator'
      : role == 'MENTOR'
      ? 'Mentor'
      : 'Student';

  bool _strongPassword(String value) =>
      value.length >= 8 &&
      value.contains(RegExp(r'[A-Z]')) &&
      value.contains(RegExp(r'[a-z]')) &&
      value.contains(RegExp(r'[0-9]'));

  void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    AppFeedback.error(context, message);
  }

  Future<void> _confirmSignOut() async {
    if (_signingOut || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await context.read<Session>().signOut();
    } on Object catch (error) {
      if (mounted) {
        AppFeedback.error(
          context,
          error,
          message: 'Could not sign out. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _showChangePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final session = context.read<Session>();
    var busy = false;
    bool? changed;
    try {
      changed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Change password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'At least 8 characters with upper, lower and numeric characters.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final currentPassword = current.text;
                        final newPassword = next.text;
                        if (currentPassword.trim().isEmpty) {
                          _showError(
                            dialogContext,
                            'Enter your current password.',
                          );
                          return;
                        }
                        if (!_strongPassword(newPassword)) {
                          _showError(
                            dialogContext,
                            'Use at least 8 characters with upper, lower and numeric characters.',
                          );
                          return;
                        }
                        setDialogState(() => busy = true);
                        try {
                          await session.api.post('/auth/change-password', {
                            'currentPassword': currentPassword,
                            'newPassword': newPassword,
                          });
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on ApiException catch (error) {
                          if (dialogContext.mounted) {
                            _showError(dialogContext, error.message);
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => busy = false);
                          }
                        }
                      },
                child: Text(busy ? 'Updating…' : 'Update'),
              ),
            ],
          ),
        ),
      );
    } finally {
      current.dispose();
      next.dispose();
    }
    if (changed != true || !mounted) return;
    AppFeedback.success(
      context,
      'Password changed. Sign in again to continue.',
    );
    await session.signOut();
  }

  Future<void> _showServerDialog() async {
    final session = context.read<Session>();
    final controller = TextEditingController(text: session.api.baseUrl);
    var busy = false;
    String? errorText;
    bool? saved;
    try {
      saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Server URL'),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'API base URL',
                errorText: errorText,
              ),
              onChanged: (_) {
                if (errorText != null) setDialogState(() => errorText = null);
              },
            ),
            actions: [
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final url = controller.text.trim();
                        if (url.isEmpty ||
                            (!url.startsWith('http://') &&
                                !url.startsWith('https://'))) {
                          setDialogState(() {
                            errorText =
                                'Enter a URL starting with http:// or https://';
                          });
                          return;
                        }
                        final confirmed = await showDialog<bool>(
                          context: dialogContext,
                          builder: (confirmContext) => AlertDialog(
                            title: const Text('Change server?'),
                            content: const Text(
                              'Changing the server signs you out so tokens and data from the old server are not reused.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(confirmContext, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(confirmContext, true),
                                child: const Text('Change server'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !dialogContext.mounted) return;
                        setDialogState(() => busy = true);
                        try {
                          await session.api.setBaseUrl(url);
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on Object catch (error) {
                          if (dialogContext.mounted) {
                            _showError(
                              dialogContext,
                              'Could not save server URL: $error',
                            );
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => busy = false);
                          }
                        }
                      },
                child: Text(busy ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
    if (saved != true || !mounted) return;
    AppFeedback.success(context, 'Server updated. Sign in again to continue.');
    await session.signOut();
  }
}
