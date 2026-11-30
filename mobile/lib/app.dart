import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/motion.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'repos/admin_repository.dart';
import 'repos/mentor_repository.dart';
import 'repos/student_repository.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'screens/splash_screen.dart';

class EduFlowApp extends StatelessWidget {
  const EduFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => Session(ApiClient())),
        Provider(
          create: (context) {
            final api = context.read<Session>().api;
            return RepositoriesBundle(
              admin: AdminRepository(api),
              mentor: MentorRepository(api),
              student: StudentRepository(api),
            );
          },
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'EduFlow LMS',
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Timer? _minimumHold;
  bool _holdComplete = false;

  @override
  void initState() {
    super.initState();
    context.read<Session>().restore();
    _minimumHold = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _holdComplete = true);
    });
  }

  @override
  void dispose() {
    _minimumHold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final showSplash = session.restoring || !_holdComplete;

    if (showSplash) {
      return const AppStateSwitcher(stateKey: 'splash', child: SplashScreen());
    }
    if (!session.isSignedIn) {
      return const AppStateSwitcher(stateKey: 'login', child: LoginScreen());
    }
    return AppStateSwitcher(
      stateKey: 'shell-${session.user!.id}',
      child: AppShell(
        key: ValueKey('shell-${session.user!.id}'),
        user: session.user!,
      ),
    );
  }
}
