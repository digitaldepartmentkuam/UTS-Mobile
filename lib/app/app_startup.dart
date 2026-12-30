import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/locale_provider.dart';
import '../l10n/app_localizations.dart';
import 'app_theme.dart';

class AppStartup extends ConsumerStatefulWidget {
  const AppStartup({super.key, required this.prepare, required this.child});

  final Future<void> Function() prepare;
  final Widget child;

  @override
  ConsumerState<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<AppStartup> {
  late Future<void> _ready = widget.prepare();

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.child;
        }
        return MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context)!;
              return Scaffold(
                body: Center(
                  child: snapshot.connectionState != ConnectionState.done
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.authSessionStorageUnavailable,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: () {
                                  final ready = widget.prepare();
                                  setState(() {
                                    _ready = ready;
                                  });
                                },
                                child: Text(l10n.retry),
                              ),
                            ],
                          ),
                        ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
