import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'document_viewer_screen.dart';
import '../data/document_template_store.dart';

import 'package:share_plus/share_plus.dart';

import '../../../../core/platform/web_support.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../programs/presentation/admissions_error.dart';
import '../data/public_documents_repository.dart';

final publicDocumentsRepositoryProvider = Provider(
  (ref) => PublicDocumentsRepository(ref.watch(apiHandlerProvider)),
);
final publicDocumentsProvider =
    FutureProvider.family<List<PublicDocument>, String>(
      (ref, level) => ref.watch(publicDocumentsRepositoryProvider).list(level),
      retry: (_, _) => null,
    );

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});
  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String _level = 'bachelor';
  final Set<String> _downloading = {};
  final Map<String, String> _files = {};
  final Map<String, DocumentsFailure> _failures = {};
  Timer? _timer;
  DateTime? _wakeAt;
  String label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk,
        'en' => en,
        _ => ru,
      };

  void track(DocumentsFailure failure) {
    final until = failure.retryAt;
    if (until == null ||
        !until.isAfter(DateTime.now().toUtc()) ||
        until == _wakeAt) {
      return;
    }
    _timer?.cancel();
    _wakeAt = until;
    _timer = Timer(until.difference(DateTime.now().toUtc()), () {
      _wakeAt = null;
      if (mounted) setState(() {});
    });
  }

  bool waiting(DocumentsFailure? failure) =>
      failure?.retryAt?.isAfter(DateTime.now().toUtc()) == true;

  String errorText(Object error) => applicantServerError(context);

  Future<void> download(PublicDocument document) async {
    // Templates are saved as local files and opened in a native viewer: mobile only.
    if (isWebApp) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.webFeatureUnavailable)),
      );
      return;
    }
    if (_downloading.contains(document.id) || waiting(_failures[document.id])) {
      return;
    }
    setState(() {
      _downloading.add(document.id);
      _failures.remove(document.id);
    });
    try {
      final existing = _files[document.id];
      if (existing != null && await File(existing).exists()) {
        await openFile(existing);
        return;
      }
      final template = await ref
          .read(publicDocumentsRepositoryProvider)
          .template(document);
      final file = await const DocumentTemplateStore().save(
        document.id,
        template,
      );
      if (!mounted) return;
      setState(() => _files[document.id] = file.path);
      await openFile(file.path);
    } catch (error) {
      if (mounted) {
        final failure = error is DocumentsFailure
            ? error
            : const DocumentsFailure('error');
        track(failure);
        setState(() => _failures[document.id] = failure);
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(document.id));
    }
  }

  Future<void> openFile(String path) async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => DocumentViewerScreen(path: path)),
    );
  }

  Future<void> exportFile(String id) async {
    final path = _files[id];
    if (path == null) return;
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _failures[id] = const DocumentsFailure('export'));
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final documents = ref.watch(publicDocumentsProvider(_level));
    final failure = documents.error;
    if (failure is DocumentsFailure) track(failure);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l.applicationDocumentsTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          FloatingGlassDock.clearance(context),
        ),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _level,
            decoration: InputDecoration(labelText: l.catalogLevel),
            items: [
              DropdownMenuItem(value: 'bachelor', child: Text(l.levelBachelor)),
              DropdownMenuItem(value: 'master', child: Text(l.levelMaster)),
              DropdownMenuItem(
                value: 'doctoral',
                child: Text(l.levelDoctorate),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _level = value);
            },
          ),
          const SizedBox(height: 16),
          documents.when(
            loading: () => const AppStateView.loading(),
            error: (error, _) => AppStateView(
              icon: error is DocumentsFailure && error.code == 'not_for_app'
                  ? Icons.lock_outline
                  : Icons.error_outline,
              tone: AppStateTone.error,
              title: errorText(error),
              actionLabel: label('Повторить', 'Қайталау', 'Retry'),
              onAction: waiting(error is DocumentsFailure ? error : null)
                  ? null
                  : () => ref.invalidate(publicDocumentsProvider(_level)),
            ),
            data: (items) => Column(
              children: [
                if (items.isEmpty)
                  AppStateView(
                    icon: Icons.inbox_outlined,
                    title: label(
                      'Требования пока не опубликованы',
                      'Талаптар әлі жарияланбаған',
                      'Requirements have not been published yet',
                    ),
                  ),
                for (final document in items) ...[
                  StudentGlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap:
                          document.hasTemplate &&
                              !_downloading.contains(document.id) &&
                              !waiting(_failures[document.id])
                          ? () => download(document)
                          : () => showDialog<void>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(document.name),
                                content: Text(
                                  '${document.required ? l.requirementRequired : label("Необязательно", "Міндетті емес", "Optional")}\n${label("Количество", "Саны", "Quantity")}: ${document.quantity}\n${document.form == "original"
                                      ? label("Оригинал", "Түпнұсқа", "Original")
                                      : document.form == "copy"
                                      ? label("Копия", "Көшірме", "Copy")
                                      : document.form}',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(l.calendarClose),
                                  ),
                                ],
                              ),
                            ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 96),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      document.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        height: 1.25,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${document.required ? l.requirementRequired : label("Необязательно", "Міндетті емес", "Optional")} · ${document.quantity} · ${document.form == "original"
                                          ? label("Оригинал", "Түпнұсқа", "Original")
                                          : document.form == "copy"
                                          ? label("Копия", "Көшірме", "Copy")
                                          : document.form}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Tooltip(
                                message: document.hasTemplate
                                    ? label(
                                        'Предпросмотр документа',
                                        'Құжатты алдын ала қарау',
                                        'Preview document',
                                      )
                                    : label(
                                        'Требования к документу',
                                        'Құжатқа қойылатын талаптар',
                                        'Document requirements',
                                      ),
                                child: SizedBox(
                                  width: 40,
                                  child: _downloading.contains(document.id)
                                      ? const Center(
                                          child: SizedBox.square(
                                            dimension: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      : Icon(
                                          document.hasTemplate
                                              ? Icons.description_outlined
                                              : Icons.info_outline_rounded,
                                          color: document.hasTemplate
                                              ? AppColors.primary
                                              : AppColors.textMuted,
                                          size: document.hasTemplate ? 27 : 24,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_failures[document.id] case final error?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(errorText(error)),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
