import 'package:flutter/widgets.dart';

import '../../notifications/domain/notification_link.dart';

typedef LoginRouteFactory = Route<void> Function({
  String? initialUsername,
  NotificationTarget? initialNotificationTarget,
});

/// Receives the login route from the app without choosing its Navigator.
class LoginRouteScope extends InheritedWidget {
  const LoginRouteScope({
    super.key,
    required this.createRoute,
    required super.child,
  });

  final LoginRouteFactory createRoute;

  static Route<void> routeOf(
    BuildContext context, {
    String? initialUsername,
    NotificationTarget? initialNotificationTarget,
  }) {
    final scope = context.getInheritedWidgetOfExactType<LoginRouteScope>();
    assert(scope != null, 'Install LoginRouteScope above the app Navigator.');
    return scope!.createRoute(
      initialUsername: initialUsername,
      initialNotificationTarget: initialNotificationTarget,
    );
  }

  @override
  bool updateShouldNotify(LoginRouteScope oldWidget) =>
      createRoute != oldWidget.createRoute;
}
