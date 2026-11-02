import 'package:flutter/material.dart';

import '../../app/app_navigator_observer.dart';
import 'global_settings_button.dart';
import 'quick_settings_sheet.dart';

class GlobalSettingsOverlay extends StatefulWidget {
  const GlobalSettingsOverlay({
    super.key,
    required this.navigatorKey,
    required this.navigatorObserver,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final AppNavigatorObserver navigatorObserver;

  @override
  State<GlobalSettingsOverlay> createState() => _GlobalSettingsOverlayState();
}

class _GlobalSettingsOverlayState extends State<GlobalSettingsOverlay> {
  OverlayEntry? _entry;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _insert();
    });
  }

  void _insert() {
    if (!mounted || _entry != null) return;

    final overlay = widget.navigatorKey.currentState?.overlay;

    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (context) {
        final media = MediaQuery.of(context);

        if (_settingsOpen || media.viewInsets.bottom > 0) {
          return const SizedBox.shrink();
        }

        return ValueListenableBuilder<bool>(
          valueListenable: widget.navigatorObserver.showGlobalSettings,
          builder: (_, show, _) => show
              ? Positioned(
                  bottom: media.padding.bottom + 16,
                  right: 16,
                  child: GlobalSettingsButton(onPressed: _openSettings),
                )
              : const SizedBox.shrink(),
        );
      },
    );

    _entry = entry;
    overlay.insert(entry);
  }

  Future<void> _openSettings() async {
    if (_settingsOpen || !mounted) return;

    final navigatorContext = widget.navigatorKey.currentContext;

    if (navigatorContext == null) return;

    _settingsOpen = true;
    _entry?.markNeedsBuild();

    try {
      await showModalBottomSheet<void>(
        context: navigatorContext,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const QuickSettingsSheet(),
      );
    } finally {
      if (mounted) {
        _settingsOpen = false;
        _entry?.markNeedsBuild();
      }
    }
  }

  @override
  void dispose() {
    final entry = _entry;
    _entry = null;

    if (entry != null) {
      entry.remove();
      entry.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
