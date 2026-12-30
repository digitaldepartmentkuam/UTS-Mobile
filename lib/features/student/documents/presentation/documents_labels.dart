// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../application/documents_providers.dart';
import '../domain/document_models.dart';
import '../domain/documents_failure.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// День кампуса `yyyy-MM-dd` без часового пояса.
String? documentsDay(BuildContext context, String? value) {
  final parts = value?.split('-').map(int.tryParse).toList();
  if (parts == null || parts.length != 3 || parts.contains(null)) return null;
  return DateFormat.yMMMd(_locale(context))
      .format(DateTime(parts[0]!, parts[1]!, parts[2]!));
}

/// Момент UTC по времени кампуса: «29 дек. 15:00», другой год — с годом.
String documentsMoment(BuildContext context, WidgetRef ref, DateTime moment) {
  final campus = ref.watch(documentsCampusTimeProvider)(moment);
  final locale = _locale(context);
  final format = campus.year == ref.watch(documentsYearProvider)
      ? DateFormat.MMMd(locale)
      : DateFormat.yMMMd(locale);
  return format.add_Hm().format(campus);
}

String documentTitle(AppLocalizations l, StudentDocument document) =>
    document.title.isEmpty ? l.documentsTitle : document.title;

/// Слова для справки и заявления разные: справку подписывает университет.
String documentStatusLabel(AppLocalizations l, StudentDocument document) {
  final certificate = document.kind == DocumentKind.certificate;
  return switch (document.status) {
    DocumentStatus.signing =>
      document.canSign
          ? l.documentsStatusWaiting
          : certificate
          ? l.documentsStatusPreparing
          : l.documentsStatusReview,
    DocumentStatus.signed || DocumentStatus.noSignatures =>
      certificate ? l.documentsStatusReady : l.documentsStatusSigned,
    DocumentStatus.rejected => l.documentsStatusRejected,
    DocumentStatus.withdrawn =>
      certificate
          ? l.documentsStatusCertificateWithdrawn
          : l.documentsStatusWithdrawn,
    DocumentStatus.unknown => l.documentsStatusInWork,
  };
}

/// Янтарный — ждёт студента, синий — идёт без него, зелёный — готово,
/// красный — отказ, серый — история.
Color documentStatusColor(StudentDocument document) =>
    switch (document.status) {
      DocumentStatus.signing =>
        document.canSign ? AppColors.warning : AppColors.primary,
      DocumentStatus.signed ||
      DocumentStatus.noSignatures => AppColors.success,
      DocumentStatus.rejected => AppColors.error,
      DocumentStatus.withdrawn ||
      DocumentStatus.unknown => AppColors.textSecondary,
    };

/// У кого документ сейчас, кроме самого студента.
String? documentCurrentSigner(StudentDocument document) {
  if (document.status != DocumentStatus.signing || document.canSign) {
    return null;
  }
  for (final signature in document.signatures) {
    if (signature.canSignNow && signature.signerName.isNotEmpty) {
      return signature.signerName;
    }
  }
  return null;
}

IconData documentKindIcon(DocumentKind kind) => switch (kind) {
  DocumentKind.certificate => Icons.verified_outlined,
  _ => Icons.description_outlined,
};

String ecpStateLabel(AppLocalizations l, EcpState state) => !state.enabled
    ? l.documentsSignOff
    : switch (state.binding) {
        EcpBindingState.none => l.documentsEcpNone,
        EcpBindingState.pending => l.documentsEcpPending,
        EcpBindingState.rejected => l.documentsEcpRejected,
        EcpBindingState.mismatch => l.documentsEcpMismatch,
        EcpBindingState.confirmed => l.documentsEcpConfirmed,
        EcpBindingState.unknown => l.documentsEcpUnknown,
      };

Color ecpStateColor(EcpState state) => !state.enabled
    ? AppColors.textSecondary
    : switch (state.binding) {
        EcpBindingState.confirmed => AppColors.success,
        EcpBindingState.none || EcpBindingState.pending => AppColors.warning,
        EcpBindingState.rejected ||
        EcpBindingState.mismatch => AppColors.error,
        EcpBindingState.unknown => AppColors.textSecondary,
      };

String serviceBlockLabel(BuildContext context, DocumentService service) {
  final l = context.l10n;
  final day = documentsDay(context, service.opensOn);
  return switch (service.reason) {
    ServiceBlockReason.notOpenYet when day != null => l.documentsOpensOn(day),
    ServiceBlockReason.signingUnavailable => l.documentsSignOff,
    _ => l.documentsBlockedUnknown,
  };
}

DocumentsFailureKind documentsFailureKind(Object error) =>
    error is DocumentsFailure ? error.kind : DocumentsFailureKind.unknown;

String documentsErrorText(AppLocalizations l, Object error) =>
    switch (documentsFailureKind(error)) {
      DocumentsFailureKind.formIncomplete ||
      DocumentsFailureKind.profileIncomplete => l.documentsErrorForm,
      DocumentsFailureKind.signingUnavailable => l.documentsSignOff,
      DocumentsFailureKind.ecpNotBound => l.documentsErrorEcpNotBound,
      DocumentsFailureKind.ecpRejected => l.documentsErrorEcpRejected,
      DocumentsFailureKind.operationNotFound => l.documentsSigningExpired,
      DocumentsFailureKind.cardNotReady => l.documentsErrorCardNotReady,
      DocumentsFailureKind.alreadySigned => l.documentsErrorAlreadySigned,
      DocumentsFailureKind.notYourTurn => l.documentsErrorNotYourTurn,
      DocumentsFailureKind.documentClosed => l.documentsErrorClosed,
      DocumentsFailureKind.documentComplete => l.documentsErrorComplete,
      DocumentsFailureKind.documentChanged => l.documentsErrorChanged,
      DocumentsFailureKind.fileMissing => l.documentsErrorFileMissing,
      DocumentsFailureKind.reasonRequired => l.documentsErrorReason,
      DocumentsFailureKind.requestClosed => l.documentsErrorRequestClosed,
      DocumentsFailureKind.requestExists => l.documentsErrorRequestExists,
      DocumentsFailureKind.requestPending => l.documentsErrorRequestPending,
      DocumentsFailureKind.requestTooMany => l.documentsErrorRequestTooMany,
      DocumentsFailureKind.templateMissing => l.documentsErrorTemplate,
      DocumentsFailureKind.rateLimited => l.documentsErrorRateLimited,
      DocumentsFailureKind.notFound => l.documentsErrorNotFound,
      DocumentsFailureKind.notStudent => l.gradesErrorNotStudent,
      DocumentsFailureKind.notForApp => l.gradesErrorNotForApp,
      DocumentsFailureKind.forbidden => l.documentsErrorForbidden,
      DocumentsFailureKind.unavailable => l.documentsErrorTemporary,
      DocumentsFailureKind.network ||
      DocumentsFailureKind.timeout => l.studentUiNoInternet,
      DocumentsFailureKind.server ||
      DocumentsFailureKind.unauthorized ||
      DocumentsFailureKind.invalidResponse ||
      DocumentsFailureKind.unknown => l.documentsErrorGeneric,
    };

void showDocumentsMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// Ошибка загрузки. «Повторить» есть только там, где повтор поможет.
class DocumentsErrorView extends StatelessWidget {
  const DocumentsErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.compact = false,
  });

  final Object error;
  final VoidCallback onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = documentsFailureKind(error);
    final retryable = switch (kind) {
      DocumentsFailureKind.notStudent ||
      DocumentsFailureKind.notForApp ||
      DocumentsFailureKind.forbidden => false,
      _ => true,
    };
    return AppStateView(
      key: const Key('documents-error'),
      compact: compact,
      tone: AppStateTone.error,
      icon: switch (kind) {
        DocumentsFailureKind.network ||
        DocumentsFailureKind.timeout => Icons.cloud_off_outlined,
        DocumentsFailureKind.notFound => Icons.search_off_outlined,
        DocumentsFailureKind.unavailable => Icons.schedule_outlined,
        _ => retryable ? Icons.error_outline : Icons.lock_outline,
      },
      title: documentsErrorText(l, error),
      actionLabel: retryable ? l.studentUiRetry : null,
      onAction: retryable ? onRetry : null,
    );
  }
}
