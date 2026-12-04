import 'package:flutter/material.dart';

const studentShellRouteName = '/student';

class AppNavigatorObserver extends NavigatorObserver {
  final ValueNotifier<bool> showGlobalSettings = ValueNotifier<bool>(true);

  Route<dynamic>? _topRoute;
  bool _updateScheduled = false;
  bool _disposed = false;
  bool _academicCalendarVisible = false;

  void setAcademicCalendarVisible(bool visible) {
    if (_disposed || _academicCalendarVisible == visible) return;
    _academicCalendarVisible = visible;
    _setTopRoute(_topRoute);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _setTopRoute(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _setTopRoute(previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (identical(route, _topRoute)) {
      _setTopRoute(previousRoute);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && identical(oldRoute, _topRoute)) {
      _setTopRoute(newRoute);
    }
  }

  void _setTopRoute(Route<dynamic>? route) {
    _topRoute = route;
    if (_updateScheduled) return;

    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (_disposed) return;
      final routeName = _topRoute?.settings.name;
      final shouldShow =
          !_academicCalendarVisible &&
          routeName != studentShellRouteName &&
          !(routeName?.startsWith('$studentShellRouteName/') ?? false);
      if (showGlobalSettings.value != shouldShow) {
        showGlobalSettings.value = shouldShow;
      }
    });
  }

  void dispose() {
    _disposed = true;
    showGlobalSettings.dispose();
  }
}
