import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/auth_failure.dart';

String authFailureText(BuildContext context, AuthFailure failure) {
  final l10n = context.l10n;
  if (failure.retryAfter != null) {
    return l10n.authRetryAfter(failure.retryAfter!);
  }
  return switch (failure.type) {
    AuthFailureType.passwordWrong => l10n.profileInvalidCurrentPassword,
    AuthFailureType.sessionNotFound => l10n.authSessionNotFound,
    AuthFailureType.badSessionId => l10n.authSessionInvalid,
    AuthFailureType.accountNotFound => l10n.authAccountUnavailable,
    AuthFailureType.sessionExpired => l10n.profileSessionEnded,
    AuthFailureType.recoveryRequired ||
    AuthFailureType.loginUncertain => l10n.authRecoveryRequired,
    AuthFailureType.storageFailure => l10n.authSessionStorageUnavailable,
    AuthFailureType.unconfirmedSession => l10n.authSessionCheckUnavailable,
    AuthFailureType.invalidResponse => l10n.studentUiLoginInvalidResponse,
    AuthFailureType.rateLimited => l10n.profileUpdateRateLimited,
    AuthFailureType.connection => l10n.studentUiLoginConnection,
    AuthFailureType.timeout => l10n.studentUiLoginTimeout,
    AuthFailureType.tls => l10n.studentUiLoginTls,
    AuthFailureType.mobileSignInUnavailable => l10n.authMobileSignInUnavailable,
    AuthFailureType.server => l10n.studentUiLoginServer,
    AuthFailureType.forbidden => l10n.profileUpdateForbidden,
    _ => l10n.mobileSessionsActionFailed,
  };
}

/// Displays waiting time only; never performs or retries an operation.
class AuthRetryNotice extends StatefulWidget {
  const AuthRetryNotice({super.key, required this.until, this.onExpired});
  final DateTime until;
  final VoidCallback? onExpired;
  @override
  State<AuthRetryNotice> createState() => _AuthRetryNoticeState();
}

class _AuthRetryNoticeState extends State<AuthRetryNotice> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
      if (!widget.until.isAfter(DateTime.now().toUtc())) {
        _timer?.cancel();
        if (mounted) widget.onExpired?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds =
        (widget.until.difference(DateTime.now().toUtc()).inMilliseconds / 1000)
            .ceil();
    return seconds <= 0
        ? const SizedBox.shrink()
        : Text(context.l10n.authRetryAfter(seconds));
  }
}
