import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

const demos = [
  ('Admin', 'admin@eduflow.app', 'Admin@123'),
  ('Mentor', 'mentor.john@eduflow.app', 'Mentor@123'),
  ('Student', 'student.alice@eduflow.app', 'Student@123'),
];

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _server = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _server.text = context.read<Session>().api.baseUrl;
  }

  Future<void> _submit() async {
    final session = context.read<Session>();
    if (_identifier.text.trim().isEmpty || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email or phone and password.'),
        ),
      );
      return;
    }
    await session.api.setBaseUrl(_server.text);
    final ok = await session.signIn(_identifier.text, _password.text);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.error ?? 'Sign in failed.')),
      );
    }
  }

  void _fillDemo(int index) {
    setState(() {
      _identifier.text = demos[index].$2;
      _password.text = demos[index].$3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<Session>().busy;
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 900) {
            return Row(
              children: [
                const Expanded(child: _BrandPanel()),
                Container(width: 1, color: AppColors.line),
                SizedBox(
                  width: 480,
                  child: Center(
                    child: SingleChildScrollView(child: _form(busy: busy)),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(child: _form(busy: busy, compact: true));
        },
      ),
    );
  }

  Widget _form({required bool busy, bool compact = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 20 : 40,
        vertical: compact ? 28 : 40,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) ...[
            const Entrance(child: BrandMark(height: 28)),
            const SizedBox(height: 20),
          ],
          const Entrance(
            child: Text(
              'Sign in',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Entrance(
            delay: 80,
            child: Text(
              'Use your EduFlow account to open the workspace for your role.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Entrance(
            delay: 140,
            child: TextField(
              controller: _identifier,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Email or phone',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Entrance(
            delay: 200,
            child: TextField(
              controller: _password,
              obscureText: _obscure,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Entrance(
            delay: 260,
            child: FilledButton(
              onPressed: busy ? null : _submit,
              child: busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accentInk,
                      ),
                    )
                  : const Text('Sign in'),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Demo accounts',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          Entrance(
            delay: 320,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < demos.length; i++)
                  ActionChip(
                    label: Text(demos[i].$1),
                    onPressed: () => _fillDemo(i),
                    backgroundColor: AppColors.paper2,
                    side: const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Entrance(
            delay: 380,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.dns_outlined,
                size: 20,
                color: AppColors.muted,
              ),
              title: const Text(
                'Server settings',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              children: [
                TextField(
                  controller: _server,
                  decoration: const InputDecoration(
                    labelText: 'API base URL',
                    helperText: 'Android emulator: http://10.0.2.2:5000/api. Web: http://localhost:5000/api',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.paper2,
      padding: const EdgeInsets.all(48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Entrance(child: BrandMark(height: 32)),
          const SizedBox(height: 8),
          const Entrance(
            child: Text(
              'EduFlow',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          const Entrance(
            delay: 60,
            child: Text(
              'Academy OS',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
          const Spacer(),
          const Entrance(
            delay: 120,
            child: Text(
              'One campus.\nEvery role.',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w600,
                height: 1.12,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Entrance(
            delay: 180,
            child: Text(
              'Admissions, progress and mentoring in the same workspace. Sign in once and EduFlow opens the right view for you.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 36),
          const Entrance(
            delay: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RoleLine(
                  Icons.shield_outlined,
                  'Admin',
                  'Add students, assign batches, watch the numbers',
                ),
                _RoleLine(
                  Icons.front_hand_outlined,
                  'Mentor',
                  'Track every learner, attendance and grading',
                ),
                _RoleLine(
                  Icons.school_outlined,
                  'Student',
                  'Courses, lesson progress, marks and notices',
                ),
              ],
            ),
          ),
          const Spacer(),
          const Divider(height: 1),
          const SizedBox(height: 12),
          const Text(
            'EduFlow LMS',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _RoleLine extends StatelessWidget {
  const _RoleLine(this.icon, this.title, this.subtitle);

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 18),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
