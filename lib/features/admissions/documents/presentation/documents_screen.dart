import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'document_viewer_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../data/public_documents_repository.dart';

final publicDocumentsRepositoryProvider = Provider((ref) =>
    PublicDocumentsRepository(ref.watch(apiHandlerProvider)));
final publicDocumentsProvider = FutureProvider.family<List<PublicDocument>, String>(
    (ref, level) => ref.watch(publicDocumentsRepositoryProvider).list(level));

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
  String label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk, 'en' => en, _ => ru,
      };

  void track(DocumentsFailure failure) {
    if (failure.retryAt != null) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  bool waiting(DocumentsFailure? failure) =>
      failure?.retryAt?.isAfter(DateTime.now().toUtc()) == true;

  String errorText(Object error) {
    final code = error is DocumentsFailure ? error.code : 'error';
    return switch (code) {
      'endpoint_unavailable' => label('Сервис документов пока недоступен на сервере. Попробуйте позже.', 'Құжаттар қызметі серверде әзірге қолжетімсіз. Кейінірек қайталаңыз.', 'The documents service is not available on the server yet. Please try later.'),
      'invalid_request' => label('Выберите корректный уровень обучения', 'Оқу деңгейін дұрыс таңдаңыз', 'Select a valid education level'),
      'open' => label('Файл скачан. Нет приложения для его открытия — используйте «Поделиться».', 'Файл жүктелді. Оны ашатын қолданба жоқ — «Бөлісу» түймесін пайдаланыңыз.', 'File downloaded. No app can open it — use Share.'),
      'export' => label('Не удалось открыть меню экспорта. Файл сохранён.', 'Экспорт мәзірі ашылмады. Файл сақталды.', 'Could not open the share menu. The file is saved.'),
      'bad_id' => label('Некорректный идентификатор шаблона', 'Үлгі идентификаторы дұрыс емес', 'Invalid template identifier'),
      'not_found' => label('Шаблон недоступен. Обновите список.', 'Үлгі қолжетімсіз. Тізімді жаңартыңыз.', 'Template unavailable. Refresh the list.'),
      'not_for_app' => label('Функция недоступна', 'Бұл мүмкіндік қолжетімсіз', 'Feature unavailable'),
      'rate_limited' => label('Слишком много запросов. Повторите позже.', 'Сұраулар тым көп. Кейінірек қайталаңыз.', 'Too many requests. Try again later.'),
      _ => label('Не удалось загрузить. Повторите попытку.', 'Жүктеу мүмкін болмады. Қайталап көріңіз.', 'Could not load. Please retry.'),
    };
  }

  Future<void> download(PublicDocument document) async {
    setState(() { _downloading.add(document.id); _failures.remove(document.id); });
    try {
      final existing = _files[document.id];
      if (existing != null && await File(existing).exists()) {
        await openFile(existing);
        return;
      }
      final template = await ref.read(publicDocumentsRepositoryProvider).template(document);
      final directory = await getTemporaryDirectory();
      final folder = await Directory('${directory.path}/admission-templates').create(recursive: true);
      final file = await File('${folder.path}/${template.name}').writeAsBytes(template.bytes, flush: true);
      if (!mounted) return;
      setState(() => _files[document.id] = file.path);
      await openFile(file.path);
    } catch (error) {
      if (mounted) {
        final failure = error is DocumentsFailure ? error : const DocumentsFailure('error');
        track(failure);
        setState(() => _failures[document.id] = failure);
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(document.id));
    }
  }

  Future<void> openFile(String path) async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => DocumentViewerScreen(path: path),
    ));
  }

  Future<void> exportFile(String id) async {
    final path = _files[id];
    if (path == null) return;
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(
        files: [XFile(path)],
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (_) {
      if (mounted) setState(() => _failures[id] = const DocumentsFailure('export'));
    }
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _level,
            decoration: InputDecoration(labelText: l.catalogLevel),
            items: [
              DropdownMenuItem(value: 'bachelor', child: Text(l.levelBachelor)),
              DropdownMenuItem(value: 'master', child: Text(l.levelMaster)),
              DropdownMenuItem(value: 'doctoral', child: Text(l.levelDoctorate)),
            ],
            onChanged: (value) { if (value != null) setState(() => _level = value); },
          ),
          const SizedBox(height: 16),
          documents.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Column(children: [
              Text(errorText(error)),
              TextButton(
                onPressed: waiting(error is DocumentsFailure ? error : null)
                    ? null : () => ref.invalidate(publicDocumentsProvider(_level)),
                child: Text(label('Повторить', 'Қайталау', 'Retry')),
              ),
            ]),
            data: (items) => Column(children: [
              if (items.isEmpty) Padding(
                padding: const EdgeInsets.all(24),
                child: Text(label('Требования пока не опубликованы', 'Талаптар әлі жарияланбаған', 'Requirements have not been published yet')),
              ),
              for (final document in items) ...[
                StudentGlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: document.hasTemplate && !_downloading.contains(document.id) && !waiting(_failures[document.id])
                        ? () => download(document) : () => showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(document.name),
                            content: Text('${document.required ? l.requirementRequired : label("Необязательно", "Міндетті емес", "Optional")}\n${label("Количество", "Саны", "Quantity")}: ${document.quantity}\n${document.form == "original" ? label("Оригинал", "Түпнұсқа", "Original") : document.form == "copy" ? label("Копия", "Көшірме", "Copy") : document.form}'),
                            actions: [TextButton(onPressed: () => Navigator.pop(context),
                              child: Text(l.calendarClose))],
                          ),
                        ),
                    child: SizedBox(
                      height: 96 * MediaQuery.textScalerOf(context).scale(1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        child: Row(children: [
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(document.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, height: 1.25,
                                  fontWeight: FontWeight.w600, color: Color(0xFF111111))),
                              const SizedBox(height: 8),
                              Text('${document.required ? l.requirementRequired : label("Необязательно", "Міндетті емес", "Optional")} · ${document.quantity} · ${document.form == "original" ? label("Оригинал", "Түпнұсқа", "Original") : document.form == "copy" ? label("Копия", "Көшірме", "Copy") : document.form}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                            ],
                          )),
                          const SizedBox(width: 16),
                          Tooltip(
                            message: document.hasTemplate
                                ? label('Предпросмотр документа', 'Құжатты алдын ала қарау', 'Preview document')
                                : label('Требования к документу', 'Құжатқа қойылатын талаптар', 'Document requirements'),
                            child: SizedBox(
                              width: 40,
                              child: _downloading.contains(document.id)
                                  ? const Center(child: SizedBox.square(dimension: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2)))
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
                        ]),
                      ),
                    ),
                  ),
                ),
                if (_failures[document.id] case final error?) Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(errorText(error)),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}
