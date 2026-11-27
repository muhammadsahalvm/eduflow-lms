import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.user});

  final AuthUser user;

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
                Avatar(user.fullName, imageUrl: user.profileImage, radius: 40),
                const SizedBox(height: 14),
                Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                StatusChip(user.role),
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
                  InfoRow('Role', _roleLabel(user.role)),
                  InfoRow('Email', user.email),
                  InfoRow('Phone', user.phone),
                  InfoRow('Status', user.status),
                  InfoRow('Student ID', user.studentId),
                  InfoRow('Mentor ID', user.mentorId),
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
                  onTap: () => _showChangePassword(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.dns_outlined,
                    color: AppColors.secondary,
                  ),
                  title: const Text('Server URL'),
                  subtitle: Text(context.read<Session>().api.baseUrl),
                  onTap: () => _showServerDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => context.read<Session>().signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'EduFlow LMS, ${Fmt.date(DateTime.now())}',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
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

  void _showChangePassword(BuildContext context) {
    final current = TextEditingController();
    final next = TextEditingController();
    final session = context.read<Session>();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: current,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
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
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            child: const Text('Update'),
            onPressed: () async {
              try {
                await session.api.post('/auth/change-password', {
                  'currentPassword': current.text,
                  'newPassword': next.text,
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Password changed. Sign in again to continue.',
                      ),
                    ),
                  );
                }
                await session.signOut();
              } on ApiException catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(error.message)));
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showServerDialog(BuildContext context) {
    final session = context.read<Session>();
    final controller = TextEditingController(text: session.api.baseUrl);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Server URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'API base URL'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            child: const Text('Save'),
            onPressed: () async {
              await session.api.setBaseUrl(controller.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
          ),
        ],
      ),
    );
  }
}
