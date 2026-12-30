// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_expansion_tile.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/document_models.dart';
import '../domain/documents_failure.dart';
import 'document_pdf.dart';
import 'documents_labels.dart';
import 'widgets/document_elements.dart';

/// Документ создан; `sign` — сразу вести к подписи.
typedef ServiceSubmitted =
    void Function(BuildContext context, String documentId, {required bool sign});

/// Форма справки или заявления; у апелляции и пересдачи — причина вместо
/// предпросмотра.
class ServiceScreen extends ConsumerStatefulWidget {
  const ServiceScreen({
    super.key,
    required this.service,
    required this.onSubmitted,
  });

  final DocumentService service;
  final ServiceSubmitted onSubmitted;

  @override
  ConsumerState<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends ConsumerState<ServiceScreen> {
  static const _maxLength = 2000;
  static const _reasonMin = 10;
  static const _reasonMax = 1000;

  /// Значение отмеченного флажка по договору с сервером.
  static const _checked = 'да';

  final _formKey = GlobalKey<FormState>();
  final _texts = <String, TextEditingController>{};
  final _choices = <String, String>{};
  final _checks = <String>{};
  final _reason = TextEditingController();
  bool _sending = false;
  bool _previewing = false;
  Object? _error;

  DocumentService get _service => widget.service;
  ServiceExam? get _exam => _service.exam;
  ServiceFormKey get _key =>
      (templateId: _service.templateId, examKind: _exam?.kind);

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    _reason.dispose();
    super.dispose();
  }

  Map<String, String> _values(DocumentForm form) {
    final values = <String, String>{};
    for (final field in form.fields.where((field) => field.isInput)) {
      final value = switch (field.type) {
        FormFieldType.text => _texts[field.name]?.text.trim(),
        FormFieldType.choice => _choices[field.name],
        FormFieldType.checkbox =>
          _checks.contains(field.name) ? _checked : null,
      };
      if (value != null && value.isNotEmpty) values[field.name] = value;
    }
    return values;
  }

  bool _validate() {
    FocusManager.instance.primaryFocus?.unfocus();
    return _formKey.currentState?.validate() ?? false;
  }

  Future<void> _preview(DocumentForm form) async {
    if (_previewing || _sending || !_validate()) return;
    setState(() {
      _previewing = true;
      _error = null;
    });
    try {
      final repository = ref.read(documentsRepositoryProvider);
      final values = _values(form);
      await openDocumentPdf(
        context,
        ref,
        download: () => repository.preview(_service.templateId, values),
        title: _service.title,
        fileName: _service.title,
        // Черновик не документ: отдавать его нельзя.
        canShare: false,
      );
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _previewing = false);
    }
  }

  Future<void> _submit(DocumentForm form) async {
    if (_sending || !_validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final repository = ref.read(documentsRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final values = _values(form);
      final String? id;
      var sign = true;
      if (_exam case final exam?) {
        id = (await repository.submitExam(
          exam,
          reason: _reason.text.trim(),
          values: values,
        )).documentId;
      } else {
        final document = await repository.submit(_service.templateId, values);
        id = document.id;
        sign = document.canSign;
      }
      container
        ..invalidate(documentSectionProvider)
        ..invalidate(documentsSummaryProvider)
        ..invalidate(documentServicesProvider);
      if (!mounted) return;
      if (id == null) {
        setState(
          () => _error = const DocumentsFailure(
            DocumentsFailureKind.invalidResponse,
          ),
        );
        return;
      }
      if (_service.kind == DocumentKind.certificate) {
        showDocumentsMessage(context, context.l10n.documentsOrdered);
      }
      // Заявление без подписи не подано: сразу вести к подписи.
      widget.onSubmitted(context, id, sign: sign);
    } catch (error) {
      // Условия могли измениться, пока форма была открыта.
      container.invalidate(documentServicesProvider);
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final form = ref.watch(serviceFormProvider(_key));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(
          _service.kind == DocumentKind.certificate
              ? l.documentsGroupCertificates
              : l.documentsGroupApplications,
        ),
      ),
      body: form.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => DocumentsErrorView(
          error: error,
          onRetry: () => ref.invalidate(serviceFormProvider(_key)),
        ),
        data: (form) => Form(
          key: _formKey,
          // Поля не должны терять ввод при прокрутке, поэтому не ListView.
          child: SingleChildScrollView(
            padding: documentsPagePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _content(form),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(DocumentForm form) {
    final l = context.l10n;
    final exam = _exam;
    final until = _service.until;
    final description = form.description ?? _service.description;
    final days = form.validDays;
    final inputs = form.fields.where((field) => field.isInput).toList();
    final filled = form.fields
        .where((field) => !field.isInput && field.value != null)
        .toList();
    return [
      DocumentsHero(
        icon: documentKindIcon(_service.kind),
        title: form.name.isEmpty ? _service.title : form.name,
        lines: [
          if (exam != null) exam.subjectName,
          ?description,
          if (until != null)
            l.documentsUntil(documentsMoment(context, ref, until)),
          if (days != null) l.documentsValidDays(days),
        ],
      ),
      if (form.problems.isNotEmpty)
        DocumentsNotice(
          title: l.documentsErrorForm,
          lines: form.problems,
          isError: true,
        ),
      if (exam != null && exam.isAppeal)
        DocumentsNotice(title: l.documentsAppealWarning),
      if (inputs.isNotEmpty || exam != null)
        StudentGlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (exam != null) _reasonField(),
                for (final field in inputs) _field(field),
              ],
            ),
          ),
        ),
      if (filled.isNotEmpty)
        StudentGlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: AppExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            leading: const DocumentsIconTile(Icons.badge_outlined),
            title: Text(
              l.documentsProfileData,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final field in filled)
                DocumentsValue(label: field.label, value: field.value!),
            ],
          ),
        ),
      if (_service.callerSigns || form.signers.isNotEmpty)
        DocumentsSteps(
          title: l.documentsWhoSigns,
          steps: [
            if (_service.callerSigns)
              DocumentsStep(
                icon: Icons.draw_outlined,
                title: l.documentsYouSign,
              ),
            for (final signer in form.signers)
              // У заявлений по экзамену сервер присылает только роли.
              exam != null
                  ? DocumentsStep(
                      icon: Icons.person_outline,
                      title: signer.label,
                    )
                  : DocumentsStep(
                      icon: Icons.person_outline,
                      color: signer.people.isEmpty
                          ? AppColors.textMuted
                          : AppColors.primary,
                      title: signer.people.isEmpty
                          ? l.documentsSignerMissing
                          : signer.people.join(', '),
                      lines: [signer.label],
                    ),
          ],
        ),
      const SizedBox(height: 4),
      if (_error case final error?) _failure(error),
      if (exam == null)
        DocumentsButton(
          key: const Key('documents-preview'),
          label: l.documentsPreview,
          icon: Icons.picture_as_pdf_outlined,
          primary: false,
          busy: _previewing,
          onPressed: _sending ? null : () => _preview(form),
        ),
      DocumentsButton(
        key: const Key('documents-submit'),
        label: _service.callerSigns
            ? l.documentsContinueToSign
            : l.documentsOrder,
        busy: _sending,
        onPressed: form.problems.isNotEmpty || _previewing
            ? null
            : () => _submit(form),
      ),
    ];
  }

  Widget _failure(Object error) {
    final l = context.l10n;
    // Повтор апелляции второго заявления не создаёт, а справки — создаёт.
    final uncertain =
        _exam == null && error is DocumentsFailure && error.isUncertain;
    return DocumentsNotice(
      key: const Key('documents-form-error'),
      title: uncertain
          ? l.documentsSubmitUncertain
          : documentsErrorText(l, error),
      lines: error is DocumentsFailure ? error.messages : const [],
      isError: true,
    );
  }

  Widget _reasonField() {
    final l = context.l10n;
    final hint = l.documentsReasonLength(
      localizedNumber(context, _reasonMin),
      localizedNumber(context, _reasonMax),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: const Key('documents-reason'),
        controller: _reason,
        minLines: 3,
        maxLines: 8,
        maxLength: _reasonMax,
        decoration: InputDecoration(
          labelText: l.documentsReasonLabel,
          helperText: hint,
          alignLabelWithHint: true,
        ),
        validator: (value) =>
            (value ?? '').trim().length < _reasonMin ? hint : null,
      ),
    );
  }

  Widget _field(DocumentFormField field) {
    final l = context.l10n;
    // Звёздочка у обязательных: остальное можно оставить пустым.
    final label = field.required ? '${field.label} *' : field.label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: switch (field.type) {
        FormFieldType.text => TextFormField(
          key: ValueKey('documents-field-${field.name}'),
          controller: _texts.putIfAbsent(
            field.name,
            () => TextEditingController(text: field.value),
          ),
          minLines: field.multiline ? 3 : 1,
          maxLines: field.multiline ? 8 : 1,
          inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: field.multiline,
          ),
          validator: (value) => field.required && (value ?? '').trim().isEmpty
              ? l.documentsRequired
              : null,
        ),
        FormFieldType.choice => DropdownButtonFormField<String>(
          key: ValueKey('documents-field-${field.name}'),
          initialValue: _choices[field.name],
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final option in field.options.toSet())
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (value) =>
              setState(() => value == null ? null : _choices[field.name] = value),
          validator: (value) =>
              field.required && value == null ? l.documentsRequired : null,
        ),
        FormFieldType.checkbox => FormField<bool>(
          key: ValueKey('documents-field-${field.name}'),
          initialValue: _checks.contains(field.name),
          validator: (value) =>
              field.required && value != true ? l.documentsRequired : null,
          builder: (state) => CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.primary,
            title: Text(label),
            subtitle: state.errorText == null
                ? null
                : Text(
                    state.errorText!,
                    style: const TextStyle(color: AppColors.error),
                  ),
            value: state.value ?? false,
            onChanged: (value) {
              value == true
                  ? _checks.add(field.name)
                  : _checks.remove(field.name);
              state.didChange(value);
            },
          ),
        ),
      },
    );
  }
}
