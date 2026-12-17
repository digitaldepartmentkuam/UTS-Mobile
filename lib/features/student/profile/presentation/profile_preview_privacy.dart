import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/platform/mobile_host_channel.dart';

/// Arms the native preview protection while the student profile is visible.
class ProfilePreviewPrivacy extends StatefulWidget {
  const ProfilePreviewPrivacy({
    super.key,
    required this.enabled,
    required this.child,
  });

  final bool enabled;
  final Widget child;

  @override
  State<ProfilePreviewPrivacy> createState() => _ProfilePreviewPrivacyState();
}

class _ProfilePreviewPrivacyState extends State<ProfilePreviewPrivacy>
    with WidgetsBindingObserver {
  int _revision = 0;
  bool _armed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) _enable();
  }

  @override
  void didUpdateWidget(ProfilePreviewPrivacy oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled == oldWidget.enabled) return;
    if (widget.enabled) {
      _enable();
    } else {
      // Outgoing profile pixels can remain until the next frame is painted.
      _afterFrame(() => _setArmed(false));
    }
  }

  void _enable() {
    _setArmed(true);
    _foregroundFrame();
  }

  void _setArmed(bool armed) {
    if (_armed == armed) return;
    _armed = armed;
    _send('setProfilePrivacy', armed);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.enabled) {
      _foregroundFrame();
    }
  }

  // Release the native cover only after Flutter has painted the masked fields.
  void _foregroundFrame() {
    _afterFrame(() {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _send('profilePrivacyFrameReady');
      }
    });
  }

  void _afterFrame(VoidCallback callback) {
    final revision = ++_revision;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (mounted && revision == _revision) callback();
    });
    binding.ensureVisualUpdate();
  }

  void _send(String method, [bool? enabled]) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    unawaited(
      mobileHostChannel
          .invokeMethod<void>(method, enabled)
          .onError<MissingPluginException>((_, _) {})
          .onError<PlatformException>((_, _) {}),
    );
  }

  @override
  void dispose() {
    final binding = WidgetsBinding.instance;
    binding.removeObserver(this);
    if (_armed) {
      binding.addPostFrameCallback((_) => _setArmed(false));
      binding.ensureVisualUpdate();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
