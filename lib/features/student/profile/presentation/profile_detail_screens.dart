import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/domain/auth_repository.dart';
import '../application/person_card_controller.dart';
import '../data/api_person_card_repository.dart';
import '../domain/person_card.dart';
import 'profile_card_forms.dart';
import 'profile_edit_forms.dart';

const _cream = Color(0xFFF4F2ED);
const _maxRelatives = 8;
final _dateFormat = DateFormat('dd.MM.yyyy');
final _contactEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
final _latinName = RegExp(r"^[A-Za-z][A-Za-z '\-.]*$");
final _iinDigits = RegExp(r'^\d{12}$');

const _arrivalOptions = {
  'local': 'Местный (из этого города)',
  'came': 'Приехал(а) из другого города',
};

const _bornAbroadOptions = {'yes': 'Да, за рубежом', 'no': 'Нет'};

const _identityGapLeaves = {
  'lastNameLatin',
  'firstNameLatin',
  'iin',
  'birthDate',
  'sex',
  'nationality',
  'citizenship',
};

/// Подпись пробела из `missing`. Сервер присылает `personal.lastNameLatin` и `iin`.
String? _identityGapLabel(String key) {
  final leaf = key.split(RegExp(r'[\[.]')).last;
  if (!_identityGapLeaves.contains(leaf)) return null;
  final personal =
      key == leaf || key.startsWith('personal.') || key.startsWith('personal[');
  if (!personal) return null;
  if (leaf == 'iin') return 'ИИН';
  return cardFieldLabels[leaf];
}

/// Что ещё должен указать студент, чтобы анкета ушла на утверждение.
/// Если сервер прислал `missing`, список берётся оттуда. Иначе — те же семь полей.
List<String> _personalApprovalGaps(PersonCard card) {
  final fromServer = <String>[
    for (final key in card.missingFields)
      if (_identityGapLabel(key) case final label?) label,
  ];
  if (fromServer.isNotEmpty) return fromServer;
  final personal = card.personal;
  return [
    if ((personal.lastNameLatin ?? '').isEmpty) 'фамилия латиницей',
    if ((personal.firstNameLatin ?? '').isEmpty) 'имя латиницей',
    if (!personal.hasIin) 'ИИН',
    if (personal.birthDate == null) 'дата рождения',
    if ((personal.sex ?? '').isEmpty) 'пол',
    if ((personal.nationality ?? '').isEmpty) 'национальность',
    if ((personal.citizenship ?? '').isEmpty) 'гражданство',
  ];
}

String _personalNotice(PersonCard card) {
  if (!card.personalDataAvailable) {
    return 'Личные данные сейчас недоступны: на сервере не настроен ключ данных. Значения не показаны.';
  }
  final verified = card.personal.verifiedAt != null || card.state == 'Verified';
  if (verified) {
    return 'Учебный отдел утвердил эти данные. Самостоятельно их уже не изменить. Ошибку можно сообщить кнопкой ниже.';
  }
  if (!card.can.editPersonal) {
    return 'Сейчас изменить личные данные нельзя.';
  }
  if (card.state == 'Waiting') {
    return 'Обязательные поля заполнены. Анкета ждёт утверждения учебным отделом. До проверки каждое поле ещё можно исправить отдельно.';
  }
  const intro =
      'Эти данные заполняете вы, каждое поле своим окном. Когда будут фамилия и имя латиницей, ИИН, дата рождения, пол, национальность и гражданство, анкета уйдёт на утверждение учебному отделу.';
  final gaps = _personalApprovalGaps(card);
  if (gaps.isEmpty) return intro;
  return '$intro Сейчас не хватает: ${gaps.join(', ')}.';
}

/// Личные данные студента: он заполняет их сам, затем ждёт утверждения учебным отделом.
class ProfilePersonalDataScreen extends StatelessWidget {
  const ProfilePersonalDataScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: 'Личные данные',
    builder: (context, ref, card) {
      final p = card.personal;
      final names = _Names.of(context, ref);
      final verified = p.verifiedAt != null || card.state == 'Verified';
      final editable =
          card.can.editPersonal && card.personalDataAvailable && !verified;
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderRow(
                  icon: verified
                      ? Icons.lock_outline_rounded
                      : Icons.person_outline_rounded,
                  title: 'Личные данные',
                  card: card,
                ),
                const SizedBox(height: 12),
                _Notice(_personalNotice(card)),
                if (card.can.writeNote) ...[
                  const SizedBox(height: 8),
                  _EditButton(
                    label: 'Сообщить об ошибке',
                    icon: Icons.flag_outlined,
                    onPressed: () => _showReportDialog(context),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ..._personalFieldGroups(context, ref, card, editable, names),
        if (card.notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          _NotesCard(notes: card.notes),
        ],
      ];
    },
  );
}

List<Widget> _personalFieldGroups(
  BuildContext context,
  WidgetRef ref,
  PersonCard card,
  bool editable,
  _Names names,
) {
  final p = card.personal;
  final arrival = p.isLocal == null ? null : (p.isLocal! ? 'local' : 'came');
  final bornAbroad = p.bornAbroad == null
      ? null
      : (p.bornAbroad! ? 'yes' : 'no');
  return [
    _ContactsGroup(
      title: 'Имя латиницей, как в документе',
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: 'Фамилия',
          value: p.lastNameLatin,
          fieldKey: 'lastNameLatin',
          editKey: const Key('personal-field-last-name'),
          highlightEmpty: true,
          validator: _latinOrEmpty,
          capitalization: TextCapitalization.words,
          subtitle:
              'Латинские буквы, как в документе. Пустое поле уберёт значение.',
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: 'Имя',
          value: p.firstNameLatin,
          fieldKey: 'firstNameLatin',
          editKey: const Key('personal-field-first-name'),
          highlightEmpty: true,
          validator: _latinOrEmpty,
          capitalization: TextCapitalization.words,
          subtitle:
              'Латинские буквы, как в документе. Пустое поле уберёт значение.',
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.badge_outlined,
          title: 'Отчество',
          value: p.middleNameLatin,
          fieldKey: 'middleNameLatin',
          editKey: const Key('personal-field-middle-name'),
          validator: _latinOrEmpty,
          capitalization: TextCapitalization.words,
          subtitle: 'Латинские буквы. Пустое поле уберёт значение.',
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: 'Прежние имя и фамилия',
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: 'Прежняя фамилия',
          value: p.prevLastName,
          fieldKey: 'prevLastName',
          editKey: const Key('personal-field-prev-last'),
          capitalization: TextCapitalization.words,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: 'Прежнее имя',
          value: p.prevFirstName,
          fieldKey: 'prevFirstName',
          editKey: const Key('personal-field-prev-first'),
          capitalization: TextCapitalization.words,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.history_rounded,
          title: 'Прежнее отчество',
          value: p.prevMiddleName,
          fieldKey: 'prevMiddleName',
          editKey: const Key('personal-field-prev-middle'),
          capitalization: TextCapitalization.words,
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: 'Основное',
      rows: [
        if (p.hasIin)
          _RevealRow(
            label: 'ИИН',
            masked: p.iinMasked,
            editKey: const Key('personal-field-iin'),
            onReveal: card.can.revealIds ? _revealer(ref, 'iin') : null,
            onEdit: editable ? () => _showIinDialog(context, ref, p) : null,
          )
        else
          _ContactRow(
            icon: Icons.pin_outlined,
            label: 'ИИН',
            value: null,
            emptyLabel: 'не указан',
            highlightEmpty: true,
            editKey: const Key('personal-field-iin'),
            onEdit: editable ? () => _showIinDialog(context, ref, p) : null,
          ),
        _personalDateRow(
          context,
          ref,
          enabled: editable,
          title: 'Дата рождения',
          value: p.birthDate,
          fieldKey: 'birthDate',
          editKey: const Key('personal-field-birth'),
          lastDate: DateTime.now(),
          highlightEmpty: true,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.wc_outlined,
          title: 'Пол',
          shown: labelOf(sexLabels, p.sex),
          current: p.sex,
          options: sexLabels,
          editKey: const Key('personal-field-sex'),
          fieldKey: 'sex',
          highlightEmpty: true,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.flag_outlined,
          title: 'Национальность',
          shown: names.text('nationality', p.nationality),
          current: p.nationality,
          kind: 'nationality',
          editKey: const Key('personal-field-nationality'),
          fieldKey: 'nationality',
          highlightEmpty: true,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.public_outlined,
          title: 'Гражданство',
          shown: names.text('country', p.citizenship),
          current: p.citizenship,
          kind: 'country',
          editKey: const Key('personal-field-citizenship'),
          fieldKey: 'citizenship',
          highlightEmpty: true,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.favorite_outline_rounded,
          title: 'Семейное положение',
          shown: labelOf(maritalLabels, p.maritalStatus),
          current: p.maritalStatus,
          options: maritalLabels,
          editKey: const Key('personal-field-marital'),
          fieldKey: 'maritalStatus',
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: 'Приезд и место рождения',
      rows: [
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.home_work_outlined,
          title: 'Откуда прибыл(а)',
          shown: arrival == null ? null : _arrivalOptions[arrival],
          current: arrival,
          options: _arrivalOptions,
          editKey: const Key('personal-field-arrival'),
          apply: (body, value) {
            final local = value == null ? null : value == 'local';
            body['isLocal'] = local;
            if (local == true) {
              body['cameFromCountry'] = null;
              body['cameFromRegion'] = null;
            }
          },
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.public_outlined,
          title: 'Страна приезда',
          shown: names.text('country', p.cameFromCountry),
          current: p.cameFromCountry,
          kind: 'country',
          editKey: const Key('personal-field-from-country'),
          fieldKey: 'cameFromCountry',
          clearLocal: true,
        ),
        _personalListRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.map_outlined,
          title: 'Регион приезда',
          shown: names.text('region', p.cameFromRegion),
          current: p.cameFromRegion,
          kind: 'region',
          editKey: const Key('personal-field-from-region'),
          fieldKey: 'cameFromRegion',
          clearLocal: true,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.place_outlined,
          title: 'Место рождения',
          value: p.birthPlace,
          fieldKey: 'birthPlace',
          editKey: const Key('personal-field-birth-place'),
          capitalization: TextCapitalization.sentences,
        ),
        _personalChoiceRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.flight_takeoff_outlined,
          title: 'Родился(ась) за рубежом',
          shown: bornAbroad == null ? null : _bornAbroadOptions[bornAbroad],
          current: bornAbroad,
          options: _bornAbroadOptions,
          editKey: const Key('personal-field-born-abroad'),
          apply: (body, value) =>
              body['bornAbroad'] = value == null ? null : value == 'yes',
        ),
      ],
    ),
    const SizedBox(height: 18),
    _ContactsGroup(
      title: 'Прописка',
      rows: [
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.location_city_outlined,
          title: 'Населённый пункт',
          value: p.regPlace,
          fieldKey: 'regPlace',
          editKey: const Key('personal-field-reg-place'),
          capitalization: TextCapitalization.sentences,
        ),
        _personalTextRow(
          context,
          ref,
          enabled: editable,
          icon: Icons.signpost_outlined,
          title: 'Адрес',
          value: p.regAddress,
          fieldKey: 'regAddress',
          editKey: const Key('personal-field-reg-address'),
          capitalization: TextCapitalization.sentences,
        ),
      ],
    ),
  ];
}

String? _latinOrEmpty(String value) {
  final text = value.trim();
  if (text.isEmpty || _latinName.hasMatch(text)) return null;
  return 'Только латинские буквы';
}

_ContactRow _personalTextRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? value,
  required String fieldKey,
  required Key editKey,
  String subtitle = 'Пустое поле уберёт значение.',
  String? Function(String value)? validator,
  TextCapitalization capitalization = TextCapitalization.none,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: value,
  emptyLabel: 'не заполнено',
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => showDialog<void>(
          context: context,
          builder: (_) => _FieldEditDialog(
            icon: icon,
            title: title,
            subtitle: subtitle,
            fieldLabel: title,
            initialValue: value ?? '',
            capitalization: capitalization,
            validator: validator,
            onSave: (text) => _savePersonalChange(ref, (body) {
              final trimmed = text.trim();
              body[fieldKey] = trimmed.isEmpty ? null : trimmed;
            }),
          ),
        )
      : null,
);

_ContactRow _personalDateRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required DateTime? value,
  required String fieldKey,
  required Key editKey,
  required DateTime lastDate,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: Icons.calendar_today_outlined,
  label: title,
  value: _formatDate(value),
  emptyLabel: 'не заполнено',
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalDateDialog(
          context,
          title: title,
          value: value,
          lastDate: lastDate,
          onSave: (date) => _savePersonalChange(ref, (body) {
            body[fieldKey] = date == null ? null : isoDate(date);
          }),
        )
      : null,
);

_ContactRow _personalChoiceRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? shown,
  required String? current,
  required Map<String, String> options,
  required Key editKey,
  String? fieldKey,
  void Function(Map<String, Object?> body, String? value)? apply,
  Future<String?> Function(
    WidgetRef ref,
    void Function(Map<String, Object?> body) change,
  )?
  save,
  bool highlightEmpty = false,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: shown,
  emptyLabel: 'не указано',
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalChoiceDialog(
          context,
          title: title,
          current: current,
          options: options,
          onSave: (value) => (save ?? _savePersonalChange)(ref, (body) {
            if (apply != null) {
              apply(body, value);
            } else if (fieldKey != null) {
              body[fieldKey] = value;
            }
          }),
        )
      : null,
);

_ContactRow _personalListRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? shown,
  required String? current,
  required String kind,
  required String fieldKey,
  required Key editKey,
  bool highlightEmpty = false,
  bool clearLocal = false,
  Future<String?> Function(
    WidgetRef ref,
    void Function(Map<String, Object?> body) change,
  )?
  save,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: shown,
  emptyLabel: 'не указано',
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () async {
          final options = await _refOptions(context, ref, kind);
          if (!context.mounted || options == null) return;
          if (options.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('В справочнике нет значений.')),
            );
            return;
          }
          await _showPersonalChoiceDialog(
            context,
            title: title,
            current: current,
            options: options,
            onSave: (value) => (save ?? _savePersonalChange)(ref, (body) {
              body[fieldKey] = value;
              if (clearLocal && value != null && body['isLocal'] == true) {
                body['isLocal'] = false;
              }
            }),
          );
        }
      : null,
);

/// `null`, если справочник не загрузился: окно выбора тогда не открывается,
/// чтобы пункт «Не указано» не стёр уже сохранённое значение.
Future<Map<String, String>?> _refOptions(
  BuildContext context,
  WidgetRef ref,
  String kind,
) async {
  try {
    final lists = await ref.read(cardListsProvider.future);
    final language = Localizations.localeOf(context).languageCode;
    return {
      for (final item in lists[kind] ?? const <RefItem>[])
        if (item.isActive) item.code: item.localizedName(language),
    };
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось загрузить справочник.')),
      );
    }
    return null;
  }
}

_ContactRow _documentTextRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required String? value,
  required String fieldKey,
  required Key editKey,
  TextCapitalization capitalization = TextCapitalization.none,
}) => _ContactRow(
  icon: Icons.badge_outlined,
  label: title,
  value: value,
  emptyLabel: 'не заполнено',
  editKey: editKey,
  onEdit: enabled
      ? () => showDialog<void>(
          context: context,
          builder: (_) => _FieldEditDialog(
            icon: Icons.badge_outlined,
            title: title,
            subtitle: 'Пустое поле уберёт значение.',
            fieldLabel: title,
            initialValue: value ?? '',
            capitalization: capitalization,
            onSave: (text) => _saveDocumentChange(ref, (body) {
              final trimmed = text.trim();
              body[fieldKey] = trimmed.isEmpty ? null : trimmed;
            }),
          ),
        )
      : null,
);

_ContactRow _documentDateRow(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required String title,
  required DateTime? value,
  required String fieldKey,
  required Key editKey,
  required DateTime lastDate,
}) => _ContactRow(
  icon: Icons.calendar_today_outlined,
  label: title,
  value: _formatDate(value),
  emptyLabel: 'не заполнено',
  editKey: editKey,
  onEdit: enabled
      ? () => _showPersonalDateDialog(
          context,
          title: title,
          value: value,
          lastDate: lastDate,
          onSave: (date) => _saveDocumentChange(ref, (body) {
            body[fieldKey] = date == null ? null : isoDate(date);
          }),
        )
      : null,
);

Future<void> _showDocumentNumberDialog(
  BuildContext context,
  WidgetRef ref,
  CardDocument document,
) => showDialog<void>(
  context: context,
  builder: (_) => _MaskedValueDialog(
    title: 'Номер документа',
    subtitle: document.hasNumber
        ? 'Сейчас указан ${document.numberMasked ?? 'номер'}. Пустое поле его не меняет.'
        : 'Пустое поле оставит номер не указанным.',
    hasValue: document.hasNumber,
    clearLabel: 'Удалить номер',
    onSave: (number, clear) => _saveDocumentChange(ref, (body) {
      body['number'] = clear ? null : number;
      body['clearNumber'] = clear;
    }),
  ),
);

Future<String?> _saveDocumentChange(
  WidgetRef ref,
  void Function(Map<String, Object?> body) change,
) async {
  final card = ref.read(personCardProvider).value;
  if (card == null) return 'Анкета ещё не загружена.';
  final body = card.document.toRequestJson();
  change(body);
  final failure = await ref
      .read(personCardProvider.notifier)
      .saveDocument(body);
  return failure == null ? null : cardFailureText(failure);
}

Future<String?> _savePersonalChange(
  WidgetRef ref,
  void Function(Map<String, Object?> body) change,
) async {
  final card = ref.read(personCardProvider).value;
  if (card == null) return 'Анкета ещё не загружена.';
  final body = card.personal.toRequestJson();
  change(body);
  final failure = await ref
      .read(personCardProvider.notifier)
      .savePersonal(body);
  return failure == null ? null : cardFailureText(failure);
}

Future<void> _showPersonalChoiceDialog(
  BuildContext context, {
  required String title,
  required String? current,
  required Map<String, String> options,
  required Future<String?> Function(String? value) onSave,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ChoiceEditDialog(
    title: title,
    current: current,
    options: options,
    onSave: onSave,
  ),
);

Future<void> _showPersonalDateDialog(
  BuildContext context, {
  required String title,
  required DateTime? value,
  required DateTime lastDate,
  required Future<String?> Function(DateTime? value) onSave,
}) => showDialog<void>(
  context: context,
  builder: (_) => _DateEditDialog(
    title: title,
    value: value,
    lastDate: lastDate,
    onSave: onSave,
  ),
);

Future<void> _showIinDialog(
  BuildContext context,
  WidgetRef ref,
  CardPersonal personal,
) => showDialog<void>(
  context: context,
  builder: (_) => _IinEditDialog(
    hasIin: personal.hasIin,
    masked: personal.iinMasked,
    onSave: (iin, clear) => _savePersonalChange(ref, (body) {
      body['iin'] = clear ? null : iin;
      body['clearIin'] = clear;
    }),
  ),
);

/// Документ, удостоверяющий личность. Каждое поле сохраняется отдельно.
class ProfileDocumentScreen extends StatelessWidget {
  const ProfileDocumentScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: 'Документ, удостоверяющий личность',
    builder: (context, ref, card) {
      final d = card.document;
      final names = _Names.of(context, ref);
      final editable = card.can.editPersonal && card.personalDataAvailable;
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderRow(
                  icon: Icons.badge_outlined,
                  title: 'Документ',
                  card: card,
                ),
                if (!card.personalDataAvailable) ...[
                  const SizedBox(height: 12),
                  const _Notice(
                    'Документ сейчас недоступен: на сервере не настроен ключ данных.',
                  ),
                ],
                if (card.can.writeNote) ...[
                  const SizedBox(height: 12),
                  _EditButton(
                    label: 'Сообщить об ошибке',
                    icon: Icons.flag_outlined,
                    onPressed: () => _showReportDialog(context),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _ContactsGroup(
          title: 'Документ, удостоверяющий личность',
          rows: [
            _personalChoiceRow(
              context,
              ref,
              enabled: editable,
              icon: Icons.badge_outlined,
              title: 'Вид документа',
              shown: labelOf(documentKindLabels, d.kind),
              current: d.kind,
              options: documentKindLabels,
              editKey: const Key('document-field-kind'),
              fieldKey: 'kind',
              save: _saveDocumentChange,
              highlightEmpty: true,
            ),
            if (d.hasNumber)
              _RevealRow(
                label: 'Номер документа',
                masked: d.numberMasked,
                editKey: const Key('document-field-number'),
                onReveal: card.can.revealIds
                    ? _revealer(ref, 'documentNumber')
                    : null,
                onEdit: editable
                    ? () => _showDocumentNumberDialog(context, ref, d)
                    : null,
              )
            else
              _ContactRow(
                icon: Icons.pin_outlined,
                label: 'Номер документа',
                value: null,
                emptyLabel: 'не указан',
                highlightEmpty: true,
                editKey: const Key('document-field-number'),
                onEdit: editable
                    ? () => _showDocumentNumberDialog(context, ref, d)
                    : null,
              ),
            _documentTextRow(
              context,
              ref,
              enabled: editable,
              title: 'Серия',
              value: d.series,
              fieldKey: 'series',
              editKey: const Key('document-field-series'),
            ),
            _documentDateRow(
              context,
              ref,
              enabled: editable,
              title: 'Дата выдачи',
              value: d.issuedOn,
              fieldKey: 'issuedOn',
              editKey: const Key('document-field-issued'),
              lastDate: DateTime.now(),
            ),
            _documentDateRow(
              context,
              ref,
              enabled: editable,
              title: 'Действует до',
              value: d.validUntil,
              fieldKey: 'validUntil',
              editKey: const Key('document-field-until'),
              lastDate: DateTime(2200),
            ),
            _personalListRow(
              context,
              ref,
              enabled: editable,
              icon: Icons.account_balance_outlined,
              title: 'Кем выдан',
              shown: names.text('doc_issuer', d.issuer),
              current: d.issuer,
              kind: 'doc_issuer',
              fieldKey: 'issuer',
              editKey: const Key('document-field-issuer'),
              save: _saveDocumentChange,
            ),
            _documentTextRow(
              context,
              ref,
              enabled: editable,
              title: 'Кем выдан, если нет в списке',
              value: d.issuerText,
              fieldKey: 'issuerText',
              editKey: const Key('document-field-issuer-text'),
              capitalization: TextCapitalization.sentences,
            ),
          ],
        ),
      ];
    },
  );
}

/// Контакты студента. Каждое поле открывается своим окном: сервер всё равно
/// принимает часть целиком, поэтому при сохранении уходит вся часть, а меняется одно поле.
class ProfileContactsScreen extends StatelessWidget {
  const ProfileContactsScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: 'Контакты',
    builder: (context, ref, card) {
      final c = card.contacts;
      final user = ref.watch(authStateProvider).user;
      final phone = displayPhone(c.phone ?? user?.phoneNumber);
      final canEdit = card.can.editContacts;
      return [
        _ContactsGroup(
          title: 'Основные контакты',
          rows: [
            _ContactRow(
              icon: Icons.phone_outlined,
              label: 'Телефон',
              value: phone.isEmpty ? null : phone,
              onEdit: user == null
                  ? null
                  : () =>
                        _showPhoneEditDialog(context, ref, currentPhone: phone),
            ),
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.mail_outline_rounded,
              title: 'Электронная почта',
              value: c.email,
              fieldKey: 'email',
              editKey: const Key('contact-field-email'),
              emptyLabel: 'не заполнено',
              highlightEmpty: true,
              keyboardType: TextInputType.emailAddress,
              validator: _emailOrEmpty,
            ),
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.alternate_email_rounded,
              title: 'Дополнительная почта',
              value: c.email2,
              fieldKey: 'email2',
              editKey: const Key('contact-field-email2'),
              keyboardType: TextInputType.emailAddress,
              validator: _emailOrEmpty,
            ),
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.phone_outlined,
              title: 'Дополнительный телефон',
              value: c.phone2,
              fieldKey: 'phone2',
              editKey: const Key('contact-field-phone2'),
              keyboardType: TextInputType.phone,
              subtitle: 'Например, +7XXXXXXXXXX. Пустое поле уберёт номер.',
            ),
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.home_outlined,
              title: 'Домашний телефон',
              value: c.homePhone,
              fieldKey: 'homePhone',
              editKey: const Key('contact-field-home-phone'),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _ContactsGroup(
          title: 'Место проживания',
          rows: [
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.location_city_outlined,
              title: 'Населённый пункт',
              value: c.resPlace,
              fieldKey: 'resPlace',
              editKey: const Key('contact-field-res-place'),
              capitalization: TextCapitalization.sentences,
            ),
            _contactField(
              context,
              ref,
              enabled: canEdit,
              icon: Icons.signpost_outlined,
              title: 'Адрес',
              value: c.resAddress,
              fieldKey: 'resAddress',
              editKey: const Key('contact-field-res-address'),
              capitalization: TextCapitalization.sentences,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _ContactsGroup(
          title: 'Социальные сети',
          rows: [
            for (final network in const [
              ('vk', 'VK', Key('contact-field-vk')),
              ('facebook', 'Facebook', Key('contact-field-facebook')),
              ('instagram', 'Instagram', Key('contact-field-instagram')),
              ('telegram', 'Telegram', Key('contact-field-telegram')),
            ])
              _contactField(
                context,
                ref,
                enabled: canEdit,
                icon: Icons.link_rounded,
                title: network.$2,
                value: switch (network.$1) {
                  'vk' => c.vk,
                  'facebook' => c.facebook,
                  'instagram' => c.instagram,
                  _ => c.telegram,
                },
                fieldKey: network.$1,
                editKey: network.$3,
                subtitle: 'Ник или ссылка. Пустое поле уберёт значение.',
              ),
          ],
        ),
        const SizedBox(height: 18),
        _ContactsGroup(
          title: 'Дополнительные контактные лица',
          rows: [
            if (c.relatives.isEmpty)
              const Text(
                'Контактные лица пока не добавлены',
                style: TextStyle(fontSize: 13, color: Color(0x99111111)),
              )
            else
              for (var i = 0; i < c.relatives.length; i++)
                _ContactRow(
                  icon: Icons.person_outline_rounded,
                  label: labelOf(relativeKindLabels, c.relatives[i].kind) ?? '',
                  value: _joinParts([
                    c.relatives[i].fullName,
                    c.relatives[i].contact,
                  ], sep: ' · '),
                  editKey: Key('contact-relative-$i'),
                  onEdit: canEdit
                      ? () => _showRelativeDialog(
                          context,
                          ref,
                          index: i,
                          current: c.relatives[i],
                        )
                      : null,
                ),
          ],
          footer: !canEdit
              ? null
              : c.relatives.length >= _maxRelatives
              ? const Text(
                  'Уже добавлено 8 контактных лиц.',
                  style: TextStyle(fontSize: 12, color: Color(0x99111111)),
                )
              : _EditButton(
                  label: 'Добавить контактное лицо',
                  icon: Icons.person_add_alt_1_outlined,
                  onPressed: () => _showRelativeDialog(context, ref),
                ),
        ),
      ];
    },
  );
}

class _ContactsGroup extends StatelessWidget {
  const _ContactsGroup({required this.title, required this.rows, this.footer});

  final String title;
  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionLabel(title),
      StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._withDividers(rows),
              if (footer != null) ...[
                if (rows.isNotEmpty) const SizedBox(height: 12),
                footer!,
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

/// Сведения об учёбе: программа, степень и группа ведутся учебным отделом; общежитие — студентом.
class ProfileStudyScreen extends StatelessWidget {
  const ProfileStudyScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: 'Учёба',
    builder: (context, ref, card) {
      final s = card.study;
      final names = _Names.of(context, ref);
      final payment = s.hasGrant
          ? (s.grantType == null ? 'Грант' : 'Грант: ${s.grantType}')
          : 'Платное обучение';
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withDividers([
                _DetailRow(
                  label: 'Образовательная программа',
                  value: s.programme,
                ),
                _DetailRow(
                  label: 'Код программы',
                  value: s.officialCode,
                  emptyLabel: 'не заполнено',
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: 'Группа образовательных программ',
                  value: _joinParts([
                    s.programmeGroupCode,
                    s.programmeGroupName,
                  ], sep: ' · '),
                  emptyLabel: 'не заполнено',
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: 'Академическая степень',
                  value: names.text('degree', s.academicDegree),
                  emptyLabel: 'не назначена',
                  highlightEmpty: true,
                ),
                _DetailRow(label: 'Группа', value: s.groupName),
                _DetailRow(
                  label: 'Курс',
                  value: s.courseYear?.toString(),
                  emptyLabel: 'не заполнено',
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: 'Язык обучения',
                  value: labelOf(languageLabels, s.language),
                  emptyLabel: 'не заполнено',
                  highlightEmpty: true,
                ),
                _DetailRow(label: 'Форма обучения', value: s.studyForm),
                _DetailRow(label: 'Форма оплаты', value: payment),
                _DetailRow(
                  label: 'Дата поступления',
                  value: _formatDate(s.admissionDate),
                ),
                _DetailRow(
                  label: 'Учебный год поступления',
                  value: s.enrollmentYear,
                ),
                _DetailRow(
                  label: 'Общежитие',
                  value: labelOf(dormitoryLabels, s.dormitoryNeed),
                  emptyLabel: 'не указано',
                  highlightEmpty: true,
                ),
              ]),
            ),
          ),
        ),
        if (card.can.setDormitory) ...[
          const SizedBox(height: 16),
          _EditButton(
            label: 'Указать про общежитие',
            icon: Icons.apartment_outlined,
            onPressed: () =>
                _showDormitoryDialog(context, ref, s.dormitoryNeed),
          ),
        ],
      ];
    },
  );
}

// ───────────────────────────── общие части экранов ─────────────────────────────

/// Экран анкеты: загрузка, ошибка с повтором и содержимое из [builder].
class _CardScaffold extends ConsumerWidget {
  const _CardScaffold({required this.title, required this.builder});

  final String title;
  final List<Widget> Function(
    BuildContext context,
    WidgetRef ref,
    PersonCard card,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(personCardProvider);
    return _ProfileDetailScaffold(
      title: title,
      children: card.when(
        data: (value) => builder(context, ref, value),
        loading: () => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
        error: (_, _) => [
          StudentGlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text('Не удалось загрузить анкету.'),
                  TextButton(
                    onPressed: () => ref.invalidate(personCardProvider),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Подписи значений справочников на языке интерфейса.
class _Names {
  const _Names(this._lists, this._language);

  factory _Names.of(BuildContext context, WidgetRef ref) => _Names(
    ref.watch(cardListsProvider).value ?? const {},
    cardLanguageCode(context, ref),
  );

  final Map<String, List<RefItem>> _lists;
  final String _language;

  /// Название значения; код, которого нет в справочнике, показывается как есть.
  String? text(String kind, String? code) {
    if (code == null) return null;
    for (final item in _lists[kind] ?? const <RefItem>[]) {
      if (item.code == code) return item.localizedName(_language);
    }
    return code;
  }
}

class _ProfileDetailScaffold extends StatelessWidget {
  const _ProfileDetailScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cream,
    appBar: AppBar(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      backgroundColor: _cream,
      surfaceTintColor: Colors.transparent,
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: children,
    ),
  );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.icon,
    required this.title,
    required this.card,
  });

  final IconData icon;
  final String title;
  final PersonCard card;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            _StateBadge(card: card),
          ],
        ),
      ),
    ],
  );
}

/// Состояние проверки текстом (не только цветом): дата проверки или подпись состояния.
class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.card});

  final PersonCard card;

  @override
  Widget build(BuildContext context) {
    final verifiedAt = card.personal.verifiedAt;
    final verified = verifiedAt != null || card.state == 'Verified';
    final waiting = !verified && card.state == 'Waiting';
    final text = verifiedAt != null
        ? 'Утверждено ${_dateFormat.format(verifiedAt)}'
        : labelOf(cardStateLabels, card.state) ?? '';
    final fg = verified
        ? const Color(0xFF1F7A3E)
        : waiting
        ? AppColors.primary
        : const Color(0xB3111111);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: verified
            ? const Color(0xFFE7F6EC)
            : waiting
            ? AppColors.primary.withValues(alpha: 0.12)
            : const Color(0x14111111),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified
                ? Icons.check_circle_outline_rounded
                : Icons.schedule_rounded,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        height: 1.4,
        color: Color(0xFF111111),
      ),
    ),
  );
}

class _EditButton extends StatelessWidget {
  const _EditButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.notes});

  final List<CardNote> notes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SectionLabel('Ваши обращения'),
      StudentGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _withDividers([
              for (final note in notes.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.text,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        note.closedAt == null
                            ? 'Ждёт ответа учебного отдела'
                            : note.reply == null
                            ? 'Закрыто без ответа'
                            : 'Ответ: ${note.reply}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0x99111111),
                        ),
                      ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
      ),
    ],
  );
}

/// Значение, которое сервер отдаёт закрытым (ИИН, номер документа). Показ по запросу, в этом экране.
class _RevealRow extends StatefulWidget {
  const _RevealRow({
    required this.label,
    required this.masked,
    this.onReveal,
    this.onEdit,
    this.editKey,
  });

  final String label;
  final String? masked;
  final Future<String> Function()? onReveal;
  final VoidCallback? onEdit;
  final Key? editKey;

  @override
  State<_RevealRow> createState() => _RevealRowState();
}

class _RevealRowState extends State<_RevealRow> {
  String? _full;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_full != null) {
      setState(() => _full = null);
      return;
    }
    final reveal = widget.onReveal;
    if (reveal == null) return;
    setState(() => _busy = true);
    try {
      final value = await reveal();
      if (mounted) setState(() => _full = value);
    } on PersonCardFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(cardFailureText(failure))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось показать значение.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _full ?? widget.masked;
    final canToggle = widget.onReveal != null && widget.masked != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0x88111111),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  shown ?? '—',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: shown == null
                        ? const Color(0x70111111)
                        : const Color(0xFF111111),
                  ),
                ),
              ],
            ),
          ),
          if (widget.onEdit != null)
            IconButton(
              key: widget.editKey,
              tooltip: 'Редактировать',
              onPressed: widget.onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
          if (canToggle)
            IconButton(
              tooltip: _full == null ? 'Показать' : 'Скрыть',
              onPressed: _busy ? null : _toggle,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _full == null
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────────── сообщения и диалоги ─────────────────────────────

void _showReportDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (_) => const _ReportErrorDialog(),
  );
}

Future<String> Function() _revealer(WidgetRef ref, String field) {
  final notifier = ref.read(personCardProvider.notifier);
  return () => notifier.reveal(field);
}

class _ReportErrorDialog extends ConsumerStatefulWidget {
  const _ReportErrorDialog();

  @override
  ConsumerState<_ReportErrorDialog> createState() => _ReportErrorDialogState();
}

class _ReportErrorDialogState extends ConsumerState<_ReportErrorDialog> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.length < 5) {
      setState(() => _error = 'Опишите ошибку: минимум 5 символов.');
      return;
    }
    if (text.length > 1000) {
      setState(() => _error = 'Не больше 1000 символов.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final notifier = ref.read(personCardProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await notifier.writeNote(text);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Обращение отправлено в учебный отдел.')),
      );
      return;
    }
    setState(() {
      _sending = false;
      _error = cardFailureText(failure);
    });
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.flag_outlined,
    title: 'Сообщить об ошибке',
    subtitle:
        'Опишите, какое поле указано неверно. Обращение получит учебный отдел.',
    saving: _sending,
    confirmLabel: 'Отправить',
    onConfirm: _send,
    content: TextField(
      controller: _controller,
      maxLines: 3,
      enabled: !_sending,
      decoration: InputDecoration(
        hintText: 'Например: неверная дата рождения или фамилия',
        errorText: _error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

Future<void> _showDormitoryDialog(
  BuildContext context,
  WidgetRef ref,
  String? current,
) async {
  final notifier = ref.read(personCardProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  var selected = current == 'Provided' ? null : current;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Общежитие'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Нужно ли вам место в общежитии?'),
            const SizedBox(height: 8),
            for (final option in const <(String?, String)>[
              (null, 'Не указано'),
              ('Needed', 'Нуждаюсь'),
              ('NotNeeded', 'Не нуждаюсь'),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option.$2),
                trailing: selected == option.$1
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => setDialogState(() => selected = option.$1),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true) return;
  final failure = await notifier.saveDormitory(selected);
  if (failure != null) {
    messenger.showSnackBar(SnackBar(content: Text(cardFailureText(failure))));
  }
}

/// Центрированное модальное окно редактирования логина.
Future<void> showUsernameEditDialog(
  BuildContext context,
  WidgetRef ref, {
  required String currentUsername,
}) => showDialog<void>(
  context: context,
  builder: (_) => _FieldEditDialog(
    icon: Icons.alternate_email_rounded,
    title: 'Изменить логин',
    subtitle: 'Минимум 4 символа: латинские буквы, цифры, точка, _ или -',
    fieldLabel: 'Логин',
    initialValue: currentUsername,
    validator: (value) {
      final trimmed = value.trim();
      if (trimmed.length < 4) return 'Минимум 4 символа';
      if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(trimmed)) {
        return 'Только латиница, цифры и . _ -';
      }
      return null;
    },
    onSave: (value) async {
      final trimmed = value.trim();
      if (trimmed == currentUsername.trim()) return null;
      final result = await ref
          .read(authStateProvider.notifier)
          .updateProfile(AuthProfileUpdate(username: trimmed));
      if (result.isSaved) return null;
      return switch (result.issue) {
        AuthProfileUpdateIssue.usernameTaken => 'Этот логин уже занят',
        AuthProfileUpdateIssue.timeout => 'Сервер не ответил вовремя',
        AuthProfileUpdateIssue.connection => 'Нет соединения с сервером',
        _ => 'Не удалось сохранить логин',
      };
    },
  ),
);

String? _emailOrEmpty(String value) {
  final text = value.trim();
  if (text.isEmpty || _contactEmail.hasMatch(text)) return null;
  return 'Некорректный адрес почты';
}

/// Одно поле контактов. Тело запроса — вся часть: сервер очищает то, что не передано.
_ContactRow _contactField(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
  required IconData icon,
  required String title,
  required String? value,
  required String fieldKey,
  required Key editKey,
  String emptyLabel = 'не указано',
  bool highlightEmpty = false,
  String subtitle = 'Пустое поле уберёт значение.',
  String? Function(String value)? validator,
  TextInputType? keyboardType,
  TextCapitalization capitalization = TextCapitalization.none,
}) => _ContactRow(
  icon: icon,
  label: title,
  value: value,
  emptyLabel: emptyLabel,
  highlightEmpty: highlightEmpty,
  editKey: editKey,
  onEdit: enabled
      ? () => _showContactFieldDialog(
          context,
          ref,
          icon: icon,
          title: title,
          subtitle: subtitle,
          current: value ?? '',
          fieldKey: fieldKey,
          validator: validator,
          keyboardType: keyboardType,
          capitalization: capitalization,
        )
      : null,
);

Future<void> _showContactFieldDialog(
  BuildContext context,
  WidgetRef ref, {
  required IconData icon,
  required String title,
  required String subtitle,
  required String current,
  required String fieldKey,
  String? Function(String value)? validator,
  TextInputType? keyboardType,
  TextCapitalization capitalization = TextCapitalization.none,
}) => showDialog<void>(
  context: context,
  builder: (_) => _FieldEditDialog(
    icon: icon,
    title: title,
    subtitle: subtitle,
    fieldLabel: title,
    initialValue: current,
    keyboardType: keyboardType,
    capitalization: capitalization,
    validator: validator,
    onSave: (value) => _saveContactsChange(ref, (body) {
      final text = value.trim();
      body[fieldKey] = text.isEmpty ? null : text;
    }),
  ),
);

Future<void> _showRelativeDialog(
  BuildContext context,
  WidgetRef ref, {
  int? index,
  CardRelative? current,
}) => showDialog<void>(
  context: context,
  builder: (_) => _RelativeEditDialog(
    initialKind: current?.kind ?? 'Mother',
    initialName: current?.fullName ?? '',
    initialContact: current?.contact ?? '',
    canDelete: index != null,
    onSave: (kind, name, contact) {
      final relatives = _currentRelatives(ref);
      final item = {'kind': kind, 'fullName': name, 'contact': contact};
      if (index == null) {
        if (relatives.length >= _maxRelatives) {
          return Future.value('Не больше $_maxRelatives контактных лиц.');
        }
        relatives.add(item);
      } else if (index >= relatives.length) {
        return Future.value(
          'Это контактное лицо уже изменено. Откройте список ещё раз.',
        );
      } else {
        relatives[index] = item;
      }
      return _saveContactsChange(ref, (body) => body['relatives'] = relatives);
    },
    onDelete: index == null
        ? null
        : () {
            final relatives = _currentRelatives(ref);
            if (index >= relatives.length) return Future.value(null);
            relatives.removeAt(index);
            return _saveContactsChange(
              ref,
              (body) => body['relatives'] = relatives,
            );
          },
  ),
);

List<Map<String, Object?>> _currentRelatives(WidgetRef ref) => [
  for (final relative
      in ref.read(personCardProvider).value?.contacts.relatives ??
          const <CardRelative>[])
    relative.toJson(),
];

Future<String?> _saveContactsChange(
  WidgetRef ref,
  void Function(Map<String, Object?> body) change,
) async {
  final card = ref.read(personCardProvider).value;
  if (card == null) return 'Анкета ещё не загружена.';
  final body = card.contacts.toRequestJson();
  change(body);
  // Телефон анкеты — номер аккаунта. Берём его из сессии, а не из устаревшей карточки:
  // пустой phone в PUT стирает номер, а смена телефона в профиле карточку не обновляет сама.
  final accountPhone = accountPhoneForCard(
    ref.read(authStateProvider).user?.phoneNumber,
  );
  if (accountPhone != null) body['phone'] = accountPhone;
  final failure = await ref
      .read(personCardProvider.notifier)
      .saveContacts(body);
  return failure == null ? null : cardFailureText(failure);
}

Future<void> _showPhoneEditDialog(
  BuildContext context,
  WidgetRef ref, {
  required String currentPhone,
}) => showDialog<void>(
  context: context,
  builder: (_) => _FieldEditDialog(
    icon: Icons.phone_outlined,
    title: 'Изменить телефон',
    subtitle: 'Формат: +7XXXXXXXXXX',
    fieldLabel: 'Номер телефона',
    initialValue: currentPhone.isEmpty ? '+7' : currentPhone,
    keyboardType: TextInputType.phone,
    validator: (value) {
      final trimmed = value.trim();
      if (!RegExp(r'^\+7\d{10}$').hasMatch(trimmed)) {
        return 'Введите номер в формате +7XXXXXXXXXX';
      }
      return null;
    },
    onSave: (value) async {
      final digits = value.trim().substring(1);
      final result = await ref
          .read(authStateProvider.notifier)
          .updateProfile(AuthProfileUpdate(phoneNumber: digits));
      if (result.isSaved) {
        // Телефон анкеты — это номер аккаунта: после смены перечитываем карточку.
        ref.invalidate(personCardProvider);
        return null;
      }
      return switch (result.issue) {
        AuthProfileUpdateIssue.invalidPhone => 'Некорректный номер телефона',
        AuthProfileUpdateIssue.timeout => 'Сервер не ответил вовремя',
        AuthProfileUpdateIssue.connection => 'Нет соединения с сервером',
        _ => 'Не удалось сохранить телефон',
      };
    },
  ),
);

class _FieldEditDialog extends StatefulWidget {
  const _FieldEditDialog({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.fieldLabel,
    required this.initialValue,
    required this.onSave,
    this.validator,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String fieldLabel;
  final String initialValue;
  final String? Function(String value)? validator;
  final Future<String?> Function(String value) onSave;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;

  @override
  State<_FieldEditDialog> createState() => _FieldEditDialogState();
}

class _FieldEditDialogState extends State<_FieldEditDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final validation = widget.validator?.call(_controller.text);
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final saveError = await widget.onSave(_controller.text);
    if (!mounted) return;
    if (saveError != null) {
      setState(() {
        _saving = false;
        _error = saveError;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: widget.icon,
    title: widget.title,
    subtitle: widget.subtitle,
    saving: _saving,
    content: TextField(
      controller: _controller,
      autofocus: true,
      enabled: !_saving,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.capitalization,
      decoration: InputDecoration(
        labelText: widget.fieldLabel,
        errorText: _error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onSubmitted: (_) => _submit(),
    ),
    onConfirm: _submit,
  );
}

class _CenteredProfileDialog extends StatelessWidget {
  const _CenteredProfileDialog({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.onConfirm,
    this.leadingAction,
    this.confirmLabel = 'Сохранить',
    this.saving = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget content;
  final VoidCallback onConfirm;
  final Widget? leadingAction;
  final String confirmLabel;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Dialog(
      backgroundColor: const Color(0xFFFAF9F6),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboard),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: Color(0x99111111),
              ),
            ),
            const SizedBox(height: 16),
            content,
            const SizedBox(height: 18),
            Row(
              children: [
                ?leadingAction,
                const Spacer(),
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: saving ? null : onConfirm,
                  child: saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(confirmLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RelativeEditDialog extends StatefulWidget {
  const _RelativeEditDialog({
    required this.initialKind,
    required this.initialName,
    required this.initialContact,
    required this.canDelete,
    required this.onSave,
    this.onDelete,
  });

  final String initialKind;
  final String initialName;
  final String initialContact;
  final bool canDelete;
  final Future<String?> Function(String kind, String name, String? contact)
  onSave;
  final Future<String?> Function()? onDelete;

  @override
  State<_RelativeEditDialog> createState() => _RelativeEditDialogState();
}

class _RelativeEditDialogState extends State<_RelativeEditDialog> {
  late final Map<String, String> _kinds;
  late String _kind;
  late final TextEditingController _name;
  late final TextEditingController _contact;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kinds = Map<String, String>.of(relativeKindLabels);
    _kinds.putIfAbsent(widget.initialKind, () => widget.initialKind);
    _kind = widget.initialKind;
    _name = TextEditingController(text: widget.initialName);
    _contact = TextEditingController(text: widget.initialContact);
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Укажите ФИО');
      return;
    }
    await _run(
      () => widget.onSave(
        _kind,
        name,
        _contact.text.trim().isEmpty ? null : _contact.text.trim(),
      ),
    );
  }

  Future<void> _delete() async {
    final action = widget.onDelete;
    if (action == null) return;
    await _run(action);
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await action();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.person_outline_rounded,
    title: widget.canDelete ? 'Контактное лицо' : 'Новое контактное лицо',
    subtitle:
        'Кем приходится, ФИО и как связаться. Остальные контакты не меняются.',
    saving: _saving,
    onConfirm: _submit,
    leadingAction: widget.canDelete
        ? TextButton(
            onPressed: _saving ? null : _delete,
            child: Text(
              'Удалить',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          )
        : null,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _kind,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Кем приходится',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          items: [
            for (final entry in _kinds.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: _saving
              ? null
              : (value) {
                  if (value != null) setState(() => _kind = value);
                },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          enabled: !_saving,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'ФИО',
            errorText: _error,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contact,
          enabled: !_saving,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Телефон или другой способ связи',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    ),
  );
}

class _MaskedValueDialog extends StatefulWidget {
  const _MaskedValueDialog({
    required this.title,
    required this.subtitle,
    required this.hasValue,
    required this.clearLabel,
    required this.onSave,
  });

  final String title;
  final String subtitle;
  final bool hasValue;
  final String clearLabel;
  final Future<String?> Function(String? value, bool clear) onSave;

  @override
  State<_MaskedValueDialog> createState() => _MaskedValueDialogState();
}

class _MaskedValueDialogState extends State<_MaskedValueDialog> {
  final _controller = TextEditingController();
  bool _clear = false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(
      _clear || text.isEmpty ? null : text,
      _clear,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.pin_outlined,
    title: widget.title,
    subtitle: widget.subtitle,
    saving: _saving,
    onConfirm: _submit,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          enabled: !_saving && !_clear,
          decoration: InputDecoration(
            labelText: widget.title,
            errorText: _error,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.hasValue)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(widget.clearLabel),
            value: _clear,
            onChanged: _saving
                ? null
                : (value) => setState(() => _clear = value ?? false),
          ),
      ],
    ),
  );
}

class _ChoiceEditDialog extends StatefulWidget {
  const _ChoiceEditDialog({
    required this.title,
    required this.current,
    required this.options,
    required this.onSave,
  });

  final String title;
  final String? current;
  final Map<String, String> options;
  final Future<String?> Function(String? value) onSave;

  @override
  State<_ChoiceEditDialog> createState() => _ChoiceEditDialogState();
}

class _ChoiceEditDialogState extends State<_ChoiceEditDialog> {
  late String? _value;
  late final Map<String, String> _options;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _options = Map<String, String>.of(widget.options);
    final current = widget.current;
    if (current != null) _options.putIfAbsent(current, () => current);
    _value = current;
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(_value);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.edit_outlined,
    title: widget.title,
    subtitle: 'Можно оставить «Не указано», чтобы убрать значение.',
    saving: _saving,
    onConfirm: _submit,
    content: DropdownButtonFormField<String?>(
      initialValue: _value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: widget.title,
        errorText: _error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Не указано')),
        for (final entry in _options.entries)
          DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: _saving ? null : (value) => setState(() => _value = value),
    ),
  );
}

class _DateEditDialog extends StatefulWidget {
  const _DateEditDialog({
    required this.title,
    required this.value,
    required this.lastDate,
    required this.onSave,
  });

  final String title;
  final DateTime? value;
  final DateTime lastDate;
  final Future<String?> Function(DateTime? value) onSave;

  @override
  State<_DateEditDialog> createState() => _DateEditDialogState();
}

class _DateEditDialogState extends State<_DateEditDialog> {
  late DateTime? _value;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _value ?? DateTime(2005, 1, 1),
      firstDate: DateTime(1950),
      lastDate: widget.lastDate,
    );
    if (picked != null) setState(() => _value = picked);
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(_value);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.calendar_today_outlined,
    title: widget.title,
    subtitle: 'Дату можно убрать: поле останется пустым.',
    saving: _saving,
    onConfirm: _submit,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _saving ? null : _pick,
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(
            _value == null ? 'Выбрать дату' : _dateFormat.format(_value!),
          ),
        ),
        if (_value != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _saving ? null : () => setState(() => _value = null),
              child: const Text('Убрать дату'),
            ),
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
  );
}

class _IinEditDialog extends StatefulWidget {
  const _IinEditDialog({
    required this.hasIin,
    required this.masked,
    required this.onSave,
  });

  final bool hasIin;
  final String? masked;
  final Future<String?> Function(String? iin, bool clear) onSave;

  @override
  State<_IinEditDialog> createState() => _IinEditDialogState();
}

class _IinEditDialogState extends State<_IinEditDialog> {
  final _controller = TextEditingController();
  bool _clear = false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final digits = _controller.text.replaceAll(RegExp(r'[\s-]'), '');
    if (!_clear && digits.isNotEmpty && !_iinDigits.hasMatch(digits)) {
      setState(() => _error = 'ИИН — 12 цифр');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(
      _clear || digits.isEmpty ? null : digits,
      _clear,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.pin_outlined,
    title: 'ИИН',
    subtitle: widget.hasIin
        ? 'Сейчас указан ${widget.masked ?? 'номер'}. Пустое поле его не меняет.'
        : '12 цифр. Пустое поле оставит ИИН не указанным.',
    saving: _saving,
    onConfirm: _submit,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          enabled: !_saving && !_clear,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'ИИН',
            errorText: _error,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.hasIin)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Удалить ИИН'),
            value: _clear,
            onChanged: _saving
                ? null
                : (value) => setState(() => _clear = value ?? false),
          ),
      ],
    ),
  );
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.emptyLabel = '—',
    this.highlightEmpty = false,
    this.onEdit,
    this.editKey,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String emptyLabel;
  final bool highlightEmpty;
  final VoidCallback? onEdit;
  final Key? editKey;

  @override
  Widget build(BuildContext context) {
    final text = _nonEmpty(value);
    final isMissing = text == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0x88111111),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text ?? emptyLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isMissing && highlightEmpty
                        ? const Color(0xFFD97706)
                        : isMissing
                        ? const Color(0x70111111)
                        : const Color(0xFF111111),
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              key: editKey,
              tooltip: 'Редактировать',
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emptyLabel = '—',
    this.highlightEmpty = false,
  });

  final String label;
  final String? value;
  final String emptyLabel;
  final bool highlightEmpty;

  @override
  Widget build(BuildContext context) {
    final text = _nonEmpty(value);
    final isMissing = text == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0x88111111),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text ?? emptyLabel,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isMissing && highlightEmpty
                  ? const Color(0xFFD97706)
                  : isMissing
                  ? const Color(0x70111111)
                  : const Color(0xFF111111),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailDivider extends StatelessWidget {
  const _DetailDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: Color(0x10111111));
}

List<Widget> _withDividers(List<Widget> rows) {
  final result = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    if (i > 0) result.add(const _DetailDivider());
    result.add(rows[i]);
  }
  return result;
}

String? _formatDate(DateTime? date) =>
    date == null ? null : _dateFormat.format(date);

/// Непустые части через [sep]; ничего не осталось — null.
String? _joinParts(List<String?> parts, {String sep = ', '}) {
  final values = parts
      .map((part) => _nonEmpty(part))
      .whereType<String>()
      .toList();
  return values.isEmpty ? null : values.join(sep);
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
