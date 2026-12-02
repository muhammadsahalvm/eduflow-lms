import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../core/feedback.dart';
import '../core/lucide.dart';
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
  final _passwordFocus = FocusNode();
  bool _obscure = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _passwordFocus.dispose();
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
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.pink100,
              AppColors.background,
              AppColors.background,
            ],
            stops: [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: MediaQuery.sizeOf(context).width < 600
                ? Alignment.topCenter
                : Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: _form(busy: busy),
              ),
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
        const Row(
          children: [
            EduFlowLockup(markSize: 44),
            Spacer(),
            PillTag(
              'Academy OS',
              iconWidget: AppAnimatedIcon(
                AppIcons.sparkles,
                size: 13,
                color: AppColors.accent,
                trigger: AnimationTrigger.loop,
              ),
            ),
          ],
        ),
        const SizedBox(height: 36),
        Text(
          'Welcome\nback.',
          style: AppTextStyles.display.copyWith(fontSize: 38, height: 1.05),
        ),
        const SizedBox(height: 10),
        Text(
          'Sign in to open the workspace built for your role.',
          style: AppTextStyles.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 26),
        SoftCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _identifier,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                // Keep room below the email field so the password field stays
                // visible above the on-screen keyboard.
                scrollPadding: const EdgeInsets.only(bottom: 150),
                onSubmitted: (_) => _passwordFocus.requestFocus(),
                decoration: const InputDecoration(
                  labelText: 'Email or phone',
                  prefixIcon: AppAnimatedIcon(
                    AppIcons.mail,
                    color: AppColors.muted,
                    trigger: AnimationTrigger.manual,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                focusNode: _passwordFocus,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                scrollPadding: const EdgeInsets.only(bottom: 24),
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const AppAnimatedIcon(
                    AppIcons.lock,
                    color: AppColors.muted,
                    trigger: AnimationTrigger.manual,
                  ),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: AppAnimatedIcon(
                      _obscure ? AppIcons.eye : AppIcons.eyeOff,
                      size: 20,
                      color: AppColors.muted,
                      trigger: AnimationTrigger.onTap,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Sign in',
                busy: busy,
                onPressed: _submit,
                iconWidget: const AppAnimatedIcon(
                  AppIcons.arrowRight,
                  size: 18,
                  color: AppColors.accentInk,
                  trigger: AnimationTrigger.manual,
                ),
              ),
            ],
          ),
        ),
        if (showDevLoginControls) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'DEMO ACCOUNTS',
                style: AppTextStyles.micro.copyWith(fontSize: 9.5),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Divider(height: 1)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < demos.length; i++)
                _DemoChip(label: demos[i].$1, onTap: () => _fillDemo(i)),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'EduFlow · A Square Technologies',
              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
            ),
          ),
        ],
      ],
    );
  }
}

class _DemoChip extends StatelessWidget {
  const _DemoChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.pink200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppAnimatedIcon(
              AppIcons.user,
              size: 14,
              color: AppColors.accent,
              trigger: AnimationTrigger.manual,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
