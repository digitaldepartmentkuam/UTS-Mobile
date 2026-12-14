import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/admissions_draft_providers.dart';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../../../l10n/localization_extensions.dart';
import '../domain/admissions_draft.dart';
import 'personal_card_labels.dart';

class ApplicantPersonalCardEditor extends ConsumerStatefulWidget {
  const ApplicantPersonalCardEditor({
    super.key,
    required this.initialCard,
    required this.onSave,
  });
  final ApplicantPersonalCard initialCard;
  final Future<void> Function(ApplicantPersonalCard card) onSave;

  @override
  ConsumerState<ApplicantPersonalCardEditor> createState() =>
      _ApplicantPersonalCardEditorState();
}

class _ApplicantPersonalCardEditorState
    extends ConsumerState<ApplicantPersonalCardEditor> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final Map<PersonalCardField, TextEditingController> _fields;
  late Set<ApplicantSocialStatus> _statuses;
  late bool _noMiddleName, _fatherUnknown, _motherUnknown;
  late final String _baseline;
  int _step = 0;
  bool _saving = false,
      _saveError = false,
      _allowClose = false,
      _closing = false;

  ApplicantPersonalCard get _card => ApplicantPersonalCard(
    values: {
      for (final entry in _fields.entries) entry.key: entry.value.text.trim(),
    },
    socialStatuses: _statuses,
    noMiddleName: _noMiddleName,
    fatherUnknown: _fatherUnknown,
    motherUnknown: _motherUnknown,
  );
  bool get _dirty => jsonEncode(_card.toJson()) != _baseline;

  @override
  void initState() {
    super.initState();
    final card = widget.initialCard;
    _fields = {
      for (final field in PersonalCardField.values)
        field: TextEditingController(text: card.value(field)),
    };
    _statuses = {...card.socialStatuses};
    _noMiddleName = card.noMiddleName;
    _fatherUnknown = card.fatherUnknown;
    _motherUnknown = card.motherUnknown;
    _baseline = jsonEncode(_card.toJson());
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String? _validation(PersonalCardField field) {
    final l = context.l10n;
    return switch (_card.issue(field)) {
      null => null,
      CardFieldIssue.required => l.admissionDraftRequired,
      CardFieldIssue.iin => l.admissionDraftInvalidIin,
      CardFieldIssue.date => l.admissionDraftInvalidDate,
      CardFieldIssue.year => l.admissionDraftInvalidYear,
      CardFieldIssue.phone => l.admissionDraftInvalidPhone,
    };
  }

  InputDecoration _decoration(String label) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: dark
          ? colors.surfaceContainerHighest
          : const Color(0xFFF6F7F9),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    );
  }

  Widget _text(PersonalCardField field, {int lines = 1}) {
    final label = personalCardFieldLabel(context.l10n, field);
    final numeric =
        field == PersonalCardField.iin ||
        field == PersonalCardField.graduationYear;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: Key('personal-card-${field.name}'),
        controller: _fields[field],
        enabled:
            !_saving &&
            !(field == PersonalCardField.middleName && _noMiddleName),
        minLines: lines,
        maxLines: lines > 1 ? lines + 1 : 1,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: numeric
            ? TextCapitalization.none
            : TextCapitalization.words,
        keyboardType: numeric
            ? TextInputType.number
            : field == PersonalCardField.phones
            ? TextInputType.phone
            : lines > 1
            ? TextInputType.multiline
            : TextInputType.text,
        inputFormatters: numeric
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(
                  field == PersonalCardField.iin ? 12 : 4,
                ),
              ]
            : null,
        textInputAction: lines > 1
            ? TextInputAction.newline
            : TextInputAction.next,
        decoration: _decoration(label).copyWith(
          helperText: field == PersonalCardField.phones
              ? context.l10n.admissionDraftPhonesHint
              : null,
        ),
        onChanged: (_) => setState(() => _saveError = false),
        validator: (_) => _validation(field),
      ),
    );
  }

  Widget _reference(PersonalCardField field, String kind) {
    final refs = ref.watch(applicantReferencesProvider);
    final locale = Localizations.localeOf(context).languageCode;
    return refs.when(
      data: (rows) => _choice(field, {
        for (final row in rows.where((r) => r.kind == kind && r.isActive))
          row.code: switch (locale) {
            'kk' => row.nameKz ?? row.nameRu,
            'en' => row.nameEn ?? row.nameRu,
            _ => row.nameRu,
          },
      }),
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(applicantReferencesProvider),
        child: Text(context.l10n.retry),
      ),
    );
  }

  Widget _choice(PersonalCardField field, Map<String, String> choices) {
    final current = _fields[field]!.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        key: Key('personal-card-${field.name}'),
        initialValue: choices.containsKey(current) ? current : null,
        isExpanded: true,
        itemHeight: null,
        decoration: _decoration(personalCardFieldLabel(context.l10n, field)),
        items: [
          for (final entry in choices.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: _saving
            ? null
            : (value) => setState(() => _fields[field]!.text = value ?? ''),
        validator: (value) => choices.containsKey(value)
            ? null
            : context.l10n.admissionDraftRequired,
      ),
    );
  }

  Widget _date(PersonalCardField field) {
    final value = _fields[field]!.text;
    final date = cardDate(value);
    final label = personalCardFieldLabel(context.l10n, field);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FormField<String>(
        key: Key('personal-card-${field.name}'),
        initialValue: value,
        validator: (_) => _validation(field),
        builder: (state) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _saving
              ? null
              : () async {
                  FocusScope.of(context).unfocus();
                  final today = DateUtils.dateOnly(DateTime.now());
                  final initial =
                      date == null || date.isAfter(today) || date.year < 1900
                      ? field == PersonalCardField.birthDate
                            ? DateTime(today.year - 18, today.month, today.day)
                            : today
                      : date;
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(1900),
                    lastDate: today,
                  );
                  if (!mounted || picked == null) return;
                  final iso = DateFormat('yyyy-MM-dd').format(picked);
                  setState(() => _fields[field]!.text = iso);
                  state.didChange(iso);
                },
          child: InputDecorator(
            decoration: _decoration(label).copyWith(
              errorText: state.errorText,
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
            ),
            child: Text(
              date == null
                  ? value.isEmpty
                        ? context.l10n.admissionDraftChooseDate
                        : value
                  : DateFormat.yMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(date),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Text(
      label,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    ),
  );

  Widget _section(List<Widget> children) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      color: dark ? theme.colorScheme.surfaceContainer : null,
      borderColor: dark ? theme.colorScheme.outlineVariant : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  List<Widget> _pageFields() {
    final l = context.l10n;
    final List<Widget> fields = switch (_step) {
      0 => [
        _text(PersonalCardField.lastName),
        _text(PersonalCardField.firstName),
        _text(PersonalCardField.middleName),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _noMiddleName,
          title: Text(l.admissionDraftNoMiddleName),
          onChanged: _saving
              ? null
              : (value) => setState(() => _noMiddleName = value!),
        ),
        const SizedBox(height: 12),
        _choice(PersonalCardField.gender, {
          'male': l.admissionDraftMale,
          'female': l.admissionDraftFemale,
        }),
        _date(PersonalCardField.birthDate),
        _reference(PersonalCardField.nationality, 'nationality'),
        _reference(PersonalCardField.citizenship, 'country'),
      ],
      1 => [
        _text(PersonalCardField.identityNumber),
        _reference(PersonalCardField.identityIssuer, 'doc_issuer'),
        _date(PersonalCardField.identityIssuedOn),
        _text(PersonalCardField.iin),
      ],
      2 => [
        _text(PersonalCardField.institution, lines: 2),
        _text(PersonalCardField.graduationYear),
        _choice(PersonalCardField.studyLanguage, {
          'kk': l.admissionDraftKazakh,
          'ru': l.admissionDraftRussian,
          'en': l.admissionDraftEnglish,
        }),
        _text(PersonalCardField.registeredAddress, lines: 2),
        _text(PersonalCardField.phones),
      ],
      3 => <Widget>[],
      _ => [
        Text(l.admissionDraftSocialHint),
        const SizedBox(height: 12),
        FormField<bool>(
          initialValue: _statuses.isNotEmpty,
          validator: (_) =>
              _card.completedGroups.last ? null : l.admissionDraftRequired,
          builder: (state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final status in ApplicantSocialStatus.values)
                CheckboxListTile(
                  key: Key('personal-card-social-${status.name}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _statuses.contains(status),
                  title: Text(personalCardSocialLabel(l, status)),
                  onChanged: _saving
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked!) {
                              if (status == ApplicantSocialStatus.none) {
                                _statuses.clear();
                              } else {
                                _statuses.remove(ApplicantSocialStatus.none);
                              }
                              if (status ==
                                  ApplicantSocialStatus.disabilityGroup1) {
                                _statuses.remove(
                                  ApplicantSocialStatus.disabilityGroup2,
                                );
                              }
                              if (status ==
                                  ApplicantSocialStatus.disabilityGroup2) {
                                _statuses.remove(
                                  ApplicantSocialStatus.disabilityGroup1,
                                );
                              }
                              _statuses.add(status);
                            } else {
                              _statuses.remove(status);
                            }
                          });
                          state.didChange(_statuses.isNotEmpty);
                        },
                ),
              if (state.errorText != null)
                Text(
                  state.errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ],
    };
    if (_step == 0) {
      return [
        _section(fields.take(4).toList()),
        _section(fields.skip(5).toList()),
      ];
    }
    if (_step == 3) {
      return [_section(_parent(true)), _section(_parent(false))];
    }
    return [_section(fields)];
  }

  List<Widget> _parent(bool father) {
    final l = context.l10n;
    final unknown = father ? _fatherUnknown : _motherUnknown;
    return [
      _heading(father ? l.admissionDraftFather : l.admissionDraftMother),
      CheckboxListTile(
        key: Key(
          father
              ? 'personal-card-father-unknown'
              : 'personal-card-mother-unknown',
        ),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: unknown,
        title: Text(l.admissionDraftParentUnknown),
        onChanged: _saving
            ? null
            : (value) => setState(() {
                if (father) {
                  _fatherUnknown = value!;
                } else {
                  _motherUnknown = value!;
                }
              }),
      ),
      if (!unknown) ...[
        _text(
          father ? PersonalCardField.fatherName : PersonalCardField.motherName,
        ),
        _text(
          father ? PersonalCardField.fatherWork : PersonalCardField.motherWork,
        ),
        _text(
          father
              ? PersonalCardField.fatherAddress
              : PersonalCardField.motherAddress,
          lines: 2,
        ),
      ],
    ];
  }

  void _move(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _saveError = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Future<void> _continue() async {
    if (_saving || _allowClose) return;
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: .15,
        duration: const Duration(milliseconds: 220),
      );
      return;
    }
    if (_step < 4) {
      _move(_step + 1);
      return;
    }
    if (!_card.isComplete) {
      final groups = _card.completedGroups;
      final first = groups.indexOf(false);
      _move(
        first < 7
            ? 0
            : first < 9
            ? 1
            : first < 13
            ? 2
            : first < 15
            ? 3
            : 4,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _form.currentState?.validate();
      });
      return;
    }
    await _save();
  }

  Future<void> _save() async {
    if (_saving || _allowClose) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = false;
    });
    try {
      await widget.onSave(_card);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _allowClose = true;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = true;
        });
      }
    }
  }

  Future<void> _requestClose() async {
    if (_saving || _closing || _allowClose) return;
    _closing = true;
    try {
      if (_dirty) {
        final l = context.l10n;
        final discard = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.admissionDraftDiscardTitle),
            content: Text(l.admissionDraftDiscardBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.admissionDraftContinueEditing),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.admissionDraftDiscard),
              ),
            ],
          ),
        );
        if (!mounted || discard != true) return;
      }
      if (!mounted) return;
      setState(() => _allowClose = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } finally {
      _closing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final steps = [
      l.admissionDraftPersonalStep,
      l.admissionDraftIdentityStep,
      l.admissionDraftEducationStep,
      l.admissionDraftParentsStep,
      l.admissionDraftSocialStep,
    ];
    return PopScope(
      canPop: !_saving && _allowClose,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surface
            : AppColors.background,
        appBar: UniversalAppBar(
          title: Text(l.admissionPersonalCard),
          onBack: _requestClose,
          showNotifications: false,
          showSupport: false,
          actions: [
            IconButton(
              key: const Key('personal-card-close'),
              tooltip: l.admissionDraftClose,
              onPressed: _saving ? null : _requestClose,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final pinActions =
                        constraints.maxHeight >
                        300 * MediaQuery.textScalerOf(context).scale(14) / 14;
                    final actions = Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_step > 0)
                          TextButton(
                            onPressed: _saving ? null : () => _move(_step - 1),
                            child: Text(l.applicationBack),
                          ),
                        TextButton(
                          key: const Key('personal-card-save-draft'),
                          onPressed: _saving ? null : _save,
                          child: Text(l.admissionDraftSave),
                        ),
                        FilledButton(
                          key: const Key('personal-card-next'),
                          onPressed: _saving ? null : _continue,
                          child: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _step == 4
                                      ? l.admissionDraftFinish
                                      : l.applicationNext,
                                ),
                        ),
                      ],
                    );
                    final form = Form(
                      key: _form,
                      child: SingleChildScrollView(
                        key: const Key('personal-card-scroll'),
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _section([
                              Text(
                                l.admissionDraftStep(_step + 1, steps.length),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  for (var i = 0; i < steps.length; i++)
                                    Expanded(
                                      child: Container(
                                        height: 5,
                                        margin: EdgeInsetsDirectional.only(
                                          end: i == steps.length - 1 ? 0 : 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: i <= _step
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .outlineVariant,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _heading(steps[_step]),
                              Text(
                                l.admissionDraftProgress(_card.completedCount),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: _card.completionProgress,
                              ),
                            ]),
                            ..._pageFields(),
                            if (_saveError) ...[
                              const SizedBox(height: 12),
                              Text(
                                l.admissionDraftSaveError,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            if (!pinActions) actions,
                          ],
                        ),
                      ),
                    );
                    if (!pinActions) return form;
                    return Column(
                      children: [
                        Expanded(child: form),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: actions,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
