import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

typedef HousingTr = String Function(String ru, String kk, String en);

/// «Документы»: what goes with the application and what is needed before check-in.
class HousingDocumentsCard extends ConsumerStatefulWidget {
  const HousingDocumentsCard({
    required this.documents,
    required this.t,
    super.key,
  });

  final HousingDocuments documents;
  final HousingTr t;

  @override
  ConsumerState<HousingDocumentsCard> createState() =>
      _HousingDocumentsCardState();
}

enum _Item { identity, benefit, medical, receipt }

class _HousingDocumentsCardState extends ConsumerState<HousingDocumentsCard> {
  _Item? _sending;

  String _failure(HousingUploadFailureKind kind) {
    final t = widget.t;
    return switch (kind) {
      HousingUploadFailureKind.network => t(
        'Файл не отправлен: нет связи с сервером.',
        'Файл жіберілмеді: сервермен байланыс жоқ.',
        'The file was not sent: no connection to the server.',
      ),
      HousingUploadFailureKind.unauthorized => t(
        'Сессия истекла. Войдите снова.',
        'Сессия аяқталды. Қайта кіріңіз.',
        'The session has expired. Sign in again.',
      ),
      HousingUploadFailureKind.tooLarge => t(
        'Файл больше 10 МБ. Выберите файл меньше.',
        'Файл 10 МБ-тан үлкен. Кішірек файл таңдаңыз.',
        'The file is larger than 10 MB. Choose a smaller one.',
      ),
      HousingUploadFailureKind.wrongType => t(
        'Подойдёт PDF или фото JPG, PNG.',
        'PDF немесе JPG, PNG фотосы жарайды.',
        'Use a PDF or a JPG or PNG photo.',
      ),
      HousingUploadFailureKind.tooMany => t(
        'Здесь уже максимум файлов. Лишние можно удалить в анкете на сайте.',
        'Файлдар саны шегіне жетті. Артығын сайттағы анкетада жоюға болады.',
        'The limit of files is reached. Remove extra ones in your card on the website.',
      ),
      HousingUploadFailureKind.locked => t(
        'Документ уже проверен, менять его может только офис.',
        'Құжат тексерілген, оны тек кеңсе өзгерте алады.',
        'The document is already checked; only the office can change it.',
      ),
      HousingUploadFailureKind.tooOften => t(
        'Слишком много попыток. Подождите немного.',
        'Әрекет тым көп. Біраз күтіңіз.',
        'Too many attempts. Wait a little.',
      ),
      HousingUploadFailureKind.unavailable => t(
        'Не удалось загрузить файл. Попробуйте позже.',
        'Файлды жүктеу мүмкін болмады. Кейінірек көріңіз.',
        'Could not upload the file. Try later.',
      ),
    };
  }

  void _say(String text) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(text)));

  Future<T?> _choose<T>(
    String title,
    List<(T value, IconData? icon, String label)> options,
  ) => showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            for (final (index, (value, icon, label)) in options.indexed)
              ListTile(
                key: Key('housing-option-$index'),
                leading: icon == null
                    ? null
                    : Icon(icon, color: AppColors.primary),
                title: Text(label),
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    ),
  );

  Future<void> _add(_Item item) async {
    if (_sending != null) return;
    final t = widget.t;
    final repository = ref.read(housingDocumentsRepositoryProvider);
    try {
      HousingFileSlot? slot;
      String? benefit;
      switch (item) {
        case _Item.identity:
          slot = HousingFileSlot.identity;
        case _Item.receipt:
          slot = HousingFileSlot.receipt;
        case _Item.medical:
          slot = await _choose(t('Какая справка?', 'Қандай анықтама?', 'Which certificate?'), [
            (HousingFileSlot.medical075, null, t('Форма 075/у', '075/е нысаны', 'Form 075')),
            (HousingFileSlot.medical063, null, t('Форма 063 (прививки)', '063 нысаны (екпелер)', 'Form 063 (vaccinations)')),
            (HousingFileSlot.fluorography, null, t('Флюорография', 'Флюорография', 'Chest X-ray')),
          ]);
        case _Item.benefit:
          setState(() => _sending = item);
          final list = await repository.benefits();
          if (!mounted) return;
          setState(() => _sending = null);
          final language = Localizations.localeOf(context).languageCode;
          benefit = await _choose(t('Какая льгота?', 'Қандай жеңілдік?', 'Which benefit?'), [
            for (final b in list)
              (
                b.code,
                null,
                switch (language) {
                  'kk' => b.nameKk ?? b.nameRu,
                  'en' => b.nameEn ?? b.nameRu,
                  _ => b.nameRu,
                },
              ),
          ]);
          if (benefit != null) slot = HousingFileSlot.benefit;
      }
      if (slot == null || !mounted) return;
      final source = await _choose(t('Откуда взять файл?', 'Файлды қайдан аламыз?', 'Where is the file?'), [
        (HousingFileSource.camera, Icons.photo_camera_outlined, t('Сфотографировать', 'Суретке түсіру', 'Take a photo')),
        (HousingFileSource.gallery, Icons.photo_library_outlined, t('Выбрать фото', 'Фото таңдау', 'Choose a photo')),
        (HousingFileSource.file, Icons.attach_file, t('Выбрать файл (PDF)', 'Файл таңдау (PDF)', 'Choose a file (PDF)')),
      ]);
      if (source == null) return;
      final file = await ref.read(housingFilePickerProvider).pick(source);
      if (file == null || !mounted) return;
      setState(() => _sending = item);
      await repository.upload(slot, file, benefitCode: benefit);
      if (!mounted) return;
      _say(t('Документ загружен', 'Құжат жүктелді', 'Document uploaded'));
      await ref.read(myHousingProvider.notifier).reload();
    } on HousingUploadFailure catch (failure) {
      if (mounted) _say(_failure(failure.kind));
    } catch (_) {
      // The camera or the gallery is not allowed, or the file cannot be read.
      if (mounted) {
        _say(
          t(
            'Не удалось открыть файл. Проверьте разрешения приложения.',
            'Файлды ашу мүмкін болмады. Қосымша рұқсаттарын тексеріңіз.',
            'Could not open the file. Check the app permissions.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  Widget _row(_Item item, String title, HousingDocumentState? state) {
    final t = widget.t;
    final (color, icon, label) = switch (state) {
      HousingDocumentState.checked => (
        AppColors.success,
        Icons.check_circle,
        t('Проверено', 'Тексерілді', 'Checked'),
      ),
      HousingDocumentState.uploaded => (
        AppColors.warningText,
        Icons.schedule,
        t('На проверке', 'Тексеруде', 'Being checked'),
      ),
      HousingDocumentState.missing => (
        AppColors.textSecondary,
        Icons.radio_button_unchecked,
        t('Не загружено', 'Жүктелмеген', 'Not uploaded'),
      ),
      null => (
        AppColors.textSecondary,
        Icons.radio_button_unchecked,
        t(
          'Необязательно, только если есть',
          'Міндетті емес, болса ғана',
          'Optional, only if you have one',
        ),
      ),
    };
    final missing = state == null || state == HousingDocumentState.missing;
    return Padding(
      key: Key('housing-document-${item.name}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(label, style: TextStyle(color: color, fontSize: 12)),
              ],
            ),
          ),
          if (_sending == item)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          // A checked document is the office's; another benefit may still be added.
          else if (state != HousingDocumentState.checked ||
              item == _Item.benefit)
            TextButton(
              key: Key('housing-upload-${item.name}'),
              onPressed: _sending == null ? () => _add(item) : null,
              child: Text(
                missing
                    ? t('Загрузить', 'Жүктеу', 'Upload')
                    : item == _Item.receipt
                    ? t('Заменить', 'Ауыстыру', 'Replace')
                    : t('Добавить', 'Қосу', 'Add'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _step(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 2),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final documents = widget.documents;
    return StudentGlassCard(
      key: const Key('housing-documents'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.folder_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t('Документы', 'Құжаттар', 'Documents'),
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            _step(t('К заявлению', 'Өтінішке', 'With the application')),
            _row(
              _Item.identity,
              t('Удостоверение личности', 'Жеке куәлік', 'Identity document'),
              documents.identity,
            ),
            _row(
              _Item.benefit,
              t(
                'Социальный статус (льгота)',
                'Әлеуметтік мәртебе (жеңілдік)',
                'Social status (benefit)',
              ),
              documents.benefit,
            ),
            _step(t('До заселения', 'Қоныстанғанға дейін', 'Before check-in')),
            _row(
              _Item.medical,
              t('Медицинская справка', 'Медициналық анықтама', 'Medical certificate'),
              documents.medical,
            ),
            _row(
              _Item.receipt,
              t('Квитанция за проживание', 'Тұру ақысының түбіртегі', 'Receipt for the stay'),
              documents.receipt,
            ),
            const SizedBox(height: 6),
            Text(
              t(
                'Документы берутся из вашей анкеты, квитанция хранится в общежитии. PDF, JPG или PNG до 10 МБ.',
                'Құжаттар анкетаңыздан алынады, түбіртек жатақханада сақталады. PDF, JPG немесе PNG, 10 МБ дейін.',
                'Documents are taken from your card; the receipt is kept by the dormitory. PDF, JPG or PNG up to 10 MB.',
              ),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
