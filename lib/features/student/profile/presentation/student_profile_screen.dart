import 'package:material_ui/material_ui.dart';

import '../../../../app/account_profile.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({
    super.key,
    required this.onLoggedOut,
    this.onBack,
  });
  final VoidCallback onLoggedOut;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) =>
      AccountProfile(onLoggedOut: onLoggedOut, onBack: onBack);
}
