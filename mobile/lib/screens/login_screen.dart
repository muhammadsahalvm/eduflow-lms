import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/feedback.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

const demos = [
  ('Admin', 'admin@eduflow.app', 'Admin@123'),
  ('Mentor', 'mentor.john@eduflow.app', 'Mentor@123'),
  ('Student', 'student.alice@eduflow.app', 'Student@123'),
];

// Demo shortcuts and server settings are development conveniences only.
const showDevLoginControls = !kReleaseMode;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = context.read<Session>();
    if (_identifier.text.trim().isEmpty || _password.text.isEmpty) {
      AppFeedback.info(context, 'Enter your email or phone and password.');
      return;
    }
    final ok = await session.signIn(_identifier.text, _password.text);
    if (!ok && mounted) {
      AppFeedback.error(context, session.error ?? 'Sign in failed.');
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: _form(busy: busy),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form({required bool busy}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BrandMark(height: 28),
        const SizedBox(height: 28),
        const Text('Sign in', style: AppTextStyles.heading),
        const SizedBox(height: 6),
        const Text(
          'Use your EduFlow account to open the workspace for your role.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 28),
        TextField(
          controller: _identifier,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Email or phone',
            prefixIcon: Icon(Icons.mail_outline),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: _obscure,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(label: 'Sign in', busy: busy, onPressed: _submit),
        if (showDevLoginControls) ...[
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),
          const Text('Demo accounts', style: AppTextStyles.caption),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < demos.length; i++)
                ActionChip(
                  label: Text(demos[i].$1),
                  onPressed: () => _fillDemo(i),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
