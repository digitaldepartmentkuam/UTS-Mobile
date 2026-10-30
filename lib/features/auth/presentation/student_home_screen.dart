import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/student/schedule/presentation/schedule_screen.dart';

class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  bool _loggingOut = false;
  bool _redirecting = false;

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await ref.read(authStateProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/student-login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated ||
          next.status == AuthStatus.error) {
        if (_redirecting) return;
        _redirecting = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/student-login', (_) => false);
          }
        });
      }
    });
    final state = ref.watch(authStateProvider);
    final user = state.user;

    if (state.status != AuthStatus.authenticated || user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Расписание'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            key: const Key('student-logout-button'),
            tooltip: 'Выйти',
            onPressed: _loggingOut ? null : _logout,
            icon: _loggingOut
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: const SafeArea(child: ScheduleScreen()),
    );
  }
}
