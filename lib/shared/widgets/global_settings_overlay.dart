import 'package:flutter/material.dart';

import 'global_settings_button.dart';
import 'quick_settings_sheet.dart';

final studentShellActive = ValueNotifier<bool>(false);

class GlobalSettingsOverlay extends StatefulWidget {
  const GlobalSettingsOverlay({super.key, required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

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
          valueListenable: studentShellActive,
          builder: (_, active, _) => active
              ? const SizedBox.shrink()
              : Positioned(
                  bottom: media.padding.bottom + 16,
                  right: 16,
                  child: GlobalSettingsButton(onPressed: _openSettings),
                ),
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
