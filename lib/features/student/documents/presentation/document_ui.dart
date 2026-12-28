import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../admissions/documents/presentation/document_viewer_screen.dart';
import '../domain/documents.dart';

String documentStatusText(BuildContext context, DocumentStatus status) {
  final l = context.l10n;
  return switch (status) {
    DocumentStatus.signing => l.docStatusSigning,
    DocumentStatus.signed => l.docStatusSigned,
    DocumentStatus.rejected => l.docStatusRejected,
    DocumentStatus.withdrawn => l.docStatusWithdrawn,
    DocumentStatus.none => l.docStatusNone,
    DocumentStatus.unknown => l.docStatusUnknown,
  };
}

/// Текст для пользователя: отказ сервера показываем как есть.
String documentErrorText(BuildContext context, Object? error) {
  final l = context.l10n;
  if (error is! DocumentFailure) return l.docErrorUnavailable;
  return switch (error.kind) {
    DocumentFailureKind.network => l.docErrorNetwork,
    DocumentFailureKind.unauthorized => l.docErrorSession,
    DocumentFailureKind.notForApp => l.docErrorNotForApp,
    DocumentFailureKind.notFound => l.docErrorNotFound,
    DocumentFailureKind.refused => error.message ?? l.docErrorUnavailable,
    DocumentFailureKind.unavailable => l.docErrorUnavailable,
  };
}

Widget documentError(
  BuildContext context,
  Object error, {
  required VoidCallback onRetry,
}) => AppStateView(
  compact: false,
  tone: AppStateTone.error,
  icon: Icons.error_outline,
  title: documentErrorText(context, error),
  actionLabel: context.l10n.retry,
  actionIcon: Icons.refresh,
  onAction: onRetry,
);

String documentDate(DateTime? value) {
  if (value == null) return '—';
  final local = value.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)}.${local.year}';
}

/// Показывает PDF и удаляет временный файл, когда просмотр закрыт.
Future<void> showDocumentPdf(
  BuildContext context,
  File file,
  String title,
) async {
  try {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DocumentViewerScreen(path: file.path, title: title),
      ),
    );
  } finally {
    // Best effort: whatever is left goes at sign-out.
    await file.delete().then<void>((_) {}, onError: (_) {});
  }
}

void showDocumentMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
