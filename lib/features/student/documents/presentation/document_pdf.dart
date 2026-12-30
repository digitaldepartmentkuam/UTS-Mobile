import 'dart:async';
import 'dart:typed_data';

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../admissions/documents/presentation/document_viewer_screen.dart';
import '../application/documents_providers.dart';
import '../domain/documents_repository.dart';

/// Скачивает PDF, показывает его и удаляет файл после закрытия.
Future<void> openDocumentPdf(
  BuildContext context,
  WidgetRef ref, {
  required Future<Uint8List> Function() download,
  required String title,
  required String fileName,
  required bool canShare,
}) async {
  final files = ref.read(documentFilesProvider);
  final path = await files.save(await download(), fileName);
  if (!context.mounted) {
    await files.discard(path);
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _TemporaryPdfScreen(
        files: files,
        path: path,
        title: title,
        canShare: canShare,
      ),
    ),
  );
}

/// Отдаёт PDF с подписями в «Поделиться» и удаляет файл.
Future<void> shareDocumentPdf(
  BuildContext context,
  WidgetRef ref, {
  required Future<Uint8List> Function() download,
  required String fileName,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null || !box.hasSize
      ? null
      : box.localToGlobal(Offset.zero) & box.size;
  final files = ref.read(documentFilesProvider);
  final path = await files.save(await download(), fileName);
  try {
    if (!context.mounted) return;
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path)], sharePositionOrigin: origin),
    );
  } finally {
    await files.discard(path);
  }
}

/// Файл удаляется вместе с экраном, даже если его закрыла блокировка приложения.
class _TemporaryPdfScreen extends StatefulWidget {
  const _TemporaryPdfScreen({
    required this.files,
    required this.path,
    required this.title,
    required this.canShare,
  });

  final DocumentFiles files;
  final String path;
  final String title;
  final bool canShare;

  @override
  State<_TemporaryPdfScreen> createState() => _TemporaryPdfScreenState();
}

class _TemporaryPdfScreenState extends State<_TemporaryPdfScreen> {
  @override
  void dispose() {
    unawaited(widget.files.discard(widget.path));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DocumentViewerScreen(
    path: widget.path,
    title: widget.title,
    canShare: widget.canShare,
  );
}
