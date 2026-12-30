import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../../admissions/account/presentation/authenticated_applicant_shell.dart';

import 'package:flutter_application_1/features/student/shell/presentation/student_shell.dart';

class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(authStateProvider).user?.isApplicant == true
      ? const AuthenticatedApplicantShell()
      : const StudentShell();
}
