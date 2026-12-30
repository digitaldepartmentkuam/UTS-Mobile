import 'dart:async';

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../application/documents_providers.dart';
import '../domain/document_models.dart';
import 'document_screen.dart';
import 'documents_labels.dart';
import 'service_screen.dart';

// Форма ведёт к документу, а закрытый документ — обратно к форме. Переходы
// собраны здесь, чтобы экраны не зависели друг от друга.

Route<void> _documentRoute(String id, {bool sign = false}) =>
    MaterialPageRoute<void>(
      builder: (_) =>
          DocumentScreen(id: id, signOnOpen: sign, onResubmit: _resubmit),
    );

Route<void> _serviceRoute(DocumentService service) => MaterialPageRoute<void>(
  builder: (_) => ServiceScreen(
    service: service,
    onSubmitted: (context, id, {required sign}) => Navigator.of(context)
        .pushReplacement<void, void>(_documentRoute(id, sign: sign)),
  ),
);

Future<void> openDocument(BuildContext context, String id) =>
    Navigator.of(context).push<void>(_documentRoute(id));

/// Открывает услугу и снимает её метку «Новое».
Future<void> openDocumentService(
  BuildContext context,
  DocumentService service,
) {
  _markOpened(context, service);
  return Navigator.of(context).push<void>(_serviceRoute(service));
}

/// Ответа не ждём, отказ не показываем.
void _markOpened(BuildContext context, DocumentService service) {
  final container = ProviderScope.containerOf(context, listen: false);
  unawaited(
    container
        .read(documentsRepositoryProvider)
        .markSeen(service.key)
        .then<void>((_) {
          if (service.isNew) container.invalidate(documentServicesProvider);
          container.invalidate(documentsSummaryProvider);
        }, onError: (Object _) {}),
  );
}

/// «Подать заново»: можно ли, решает свежий список услуг. По одному шаблону
/// бывает несколько экзаменов, тогда студент выбирает дисциплину.
Future<void> _resubmit(BuildContext context, String templateId) async {
  final services = await ProviderScope.containerOf(context, listen: false)
      .read(documentsRepositoryProvider)
      .fetchServices();
  if (!context.mounted) return;
  final matches = services.items
      .where((item) => item.templateId == templateId && item.available)
      .toList();
  if (matches.isEmpty) {
    showDocumentsMessage(context, context.l10n.documentsResubmitUnavailable);
    return;
  }
  final service = matches.length == 1
      ? matches.single
      : await showDialog<DocumentService>(
          context: context,
          builder: (dialog) => SimpleDialog(
            title: Text(matches.first.title),
            children: [
              for (final item in matches)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(dialog).pop(item),
                  child: Text(item.exam?.subjectName ?? item.title),
                ),
            ],
          ),
        );
  if (service == null || !context.mounted) return;
  _markOpened(context, service);
  // Не ждём закрытия формы: этот экран уже заменён.
  unawaited(
    Navigator.of(context).pushReplacement<void, void>(_serviceRoute(service)),
  );
}
