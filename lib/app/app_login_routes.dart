import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/login_route_scope.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/notifications/domain/notification_link.dart';

class AppLoginRoutes extends StatelessWidget {
  const AppLoginRoutes({super.key, required this.child});

  final Widget child;

  static Route<void> create({
    String? initialUsername,
    NotificationTarget? initialNotificationTarget,
  }) => MaterialPageRoute<void>(
    builder: (_) => LoginScreen(
      initialUsername: initialUsername,
      initialNotificationTarget: initialNotificationTarget,
    ),
  );

  @override
  Widget build(BuildContext context) =>
      LoginRouteScope(createRoute: create, child: child);
}
