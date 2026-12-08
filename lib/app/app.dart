import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/providers/locale_provider.dart';
import 'package:flutter_application_1/features/welcome/welcome_screen.dart';
import 'package:flutter_application_1/features/auth/presentation/login_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/global_settings_overlay.dart';

import 'app_navigator_observer.dart';
import '../features/app_lock/presentation/app_lock_gate.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/student_home_screen.dart';
import '../features/app_lock/application/app_lock_binding.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class UtsApp extends ConsumerStatefulWidget {
  const UtsApp({super.key});

  @override
  ConsumerState<UtsApp> createState() => _UtsAppState();
}

class _UtsAppState extends ConsumerState<UtsApp> {
  late final AppNavigatorObserver _navigatorObserver;

  @override
  void initState() {
    super.initState();
    _navigatorObserver = AppNavigatorObserver();
  }

  @override
  void dispose() {
    _navigatorObserver.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final authenticated = ref.watch(authStateProvider.select(
      (state) => state.status == AuthStatus.authenticated,
    ));
    final protectedStartup = ref.watch(appLockStartupProvider).value == true;
    final loginRequested = ref.watch(appLockLoginRequestedProvider);

    return MaterialApp(
      title: 'UTS Mobile',
      debugShowCheckedModeBanner: false,

      locale: locale,

      supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],

      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
        ),
      ),

      navigatorKey: appNavigatorKey,
      navigatorObservers: [_navigatorObserver],

      home: authenticated ? const StudentHomeScreen() :
        protectedStartup || loginRequested ? const LoginScreen(restoreSession: false) : const WelcomeScreen(),
      routes: {'/student-login': (_) => const LoginScreen()},

      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: AppLockGate(child: Stack(
            fit: StackFit.expand,
            children: [
              ?child,

              GlobalSettingsOverlay(
                navigatorKey: appNavigatorKey,
                navigatorObserver: _navigatorObserver,
              ),
            ],
          )),
        );
      },
    );
  }
}
