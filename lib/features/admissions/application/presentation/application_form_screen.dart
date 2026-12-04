import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/features/admissions/documents/data/admission_document_catalog.dart';
import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';
import 'package:flutter_application_1/features/admissions/application/application/application_providers.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';
import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';

import 'application_details_screen.dart';

import 'package:flutter_application_1/features/admissions/application/domain/application_preview_data.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_study_options.dart';

import 'application_preview_screen.dart';

class ApplicationFormScreen extends ConsumerStatefulWidget {
  const ApplicationFormScreen({super.key, this.account});

  final ApplicantAccount? account;

  @override
  ConsumerState<ApplicationFormScreen> createState() =>
      _ApplicationFormScreenState();
}

class _ApplicationFormScreenState extends ConsumerState<ApplicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _lastName = TextEditingController();
  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();

  ApplicationStudyMode? _studyMode;
  ApplicationFundingType? _fundingType;
  EducationLevel _level = EducationLevel.bachelor;
  String? _program;
  int _step = 0;
  bool _submitting = false;
  final Map<String, String> _attachments = {};

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    if (account == null) return;
    _lastName.text = account.lastName;
    _firstName.text = account.firstName;
    _middleName.text = account.middleName ?? '';
    _phone.text = account.phone;
    _email.text = account.email ?? '';
  }

  @override
  void dispose() {
    for (final controller in [
      _lastName,
      _firstName,
      _middleName,
      _phone,
      _email,
      _address,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final documents = const AdmissionDocumentCatalog().documents(
      _level,
      Localizations.localeOf(context).languageCode,
    );
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.applicationCreate)),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _step,
          onStepTapped: (value) {
            if (_submitting) return;
            if (value < _step) setState(() => _step = value);
          },
          onStepContinue: () => _continue(documents, l10n),
          onStepCancel: _step == 0 ? null : () => setState(() => _step--),
          controlsBuilder: (context, details) => Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: _submitting ? null : details.onStepContinue,
                  child: Text(
                    _step == 3 ? l10n.applicationSubmit : l10n.applicationNext,
                  ),
                ),
                if (_step > 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: Text(l10n.applicationBack),
                  ),
              ],
            ),
          ),
          steps: [
            Step(
              title: Text(l10n.applicationStepProgram),
              isActive: _step >= 0,
              content: Column(
                children: [
                  DropdownButtonFormField<EducationLevel>(
                    initialValue: _level,
                    decoration: InputDecoration(
                      labelText: l10n.applicationLevel,
                    ),
                    items: EducationLevel.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(_levelName(value, l10n)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() {
                      _level = value!;
                      _program = null;
                      _attachments.clear();
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const Key('application-program-field'),
                    initialValue: _program,
                    decoration: InputDecoration(
                      labelText: l10n.applicationProgram,
                      helperText: l10n.applicationDemoPrograms,
                    ),
                    items: _demoPrograms(_level, l10n)
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    validator: (value) =>
                        value == null ? l10n.applicationRequired : null,
                    onChanged: (value) => setState(() => _program = value),
                  ),
                ],
              ),
            ),
            Step(
              title: Text(l10n.applicationStepProfile),
              isActive: _step >= 1,
              content: Column(
                children: [
                  Text(l10n.applicationPersonalWarning),
                  _field(
                    _lastName,
                    l10n.applicationLastName,
                    key: const Key('application-last-name-field'),
                    required: true,
                  ),
                  _field(
                    _firstName,
                    l10n.applicationFirstName,
                    key: const Key('application-first-name-field'),
                    required: true,
                  ),
                  _field(_middleName, l10n.applicationMiddleName),
                  _field(
                    _phone,
                    l10n.applicationPhone,
                    key: const Key('application-phone-field'),
                    required: true,
                    phone: true,
                  ),
                  _field(
                    _email,
                    l10n.applicationEmail,
                    key: const Key('application-email-field'),
                    email: true,
                  ),

                  _field(
                    _address,
                    l10n.applicationAddress,
                    key: const Key('application-address-field'),
                    required: true,
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<ApplicationStudyMode>(
                    key: const Key('application-study-mode-field'),
                    initialValue: _studyMode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.applicationStudyMode,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: ApplicationStudyMode.fullTime,
                        child: Text(l10n.applicationFullTime),
                      ),
                      DropdownMenuItem(
                        value: ApplicationStudyMode.partTime,
                        child: Text(l10n.applicationPartTime),
                      ),
                    ],
                    validator: (value) =>
                        value == null ? l10n.applicationRequired : null,
                    onChanged: (value) {
                      setState(() => _studyMode = value);
                    },
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<ApplicationFundingType>(
                    key: const Key('application-funding-type-field'),
                    initialValue: _fundingType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.applicationFundingType,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: ApplicationFundingType.grant,
                        child: Text(l10n.applicationGrant),
                      ),
                      DropdownMenuItem(
                        value: ApplicationFundingType.paid,
                        child: Text(l10n.applicationPaid),
                      ),
                    ],
                    validator: (value) =>
                        value == null ? l10n.applicationRequired : null,
                    onChanged: (value) {
                      setState(() => _fundingType = value);
                    },
                  ),
                ],
              ),
            ),
            Step(
              title: Text(l10n.applicationStepDocuments),
              isActive: _step >= 2,
              content: Column(
                children: [
                  Text(l10n.applicationFakeFilesWarning),
                  for (final document in documents)
                    Card(
                      child: ListTile(
                        title: Text(document.title),
                        subtitle: Text(
                          _attachments[document.id] ??
                              l10n.applicationNoAttachment,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: l10n.applicationAttachDemo,
                              onPressed: () => setState(
                                () => _attachments[document.id] =
                                    'demo_${document.id}.pdf',
                              ),
                              icon: const Icon(Icons.attach_file),
                            ),
                            if (_attachments.containsKey(document.id))
                              IconButton(
                                tooltip: l10n.applicationRemoveAttachment,
                                onPressed: () => setState(
                                  () => _attachments.remove(document.id),
                                ),
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Step(
              title: Text(l10n.applicationStepReview),
              isActive: _step >= 3,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l10n.applicationLevel}: ${_levelName(_level, l10n)}'),
                  Text('${l10n.applicationProgram}: ${_program ?? '—'}'),
                  Text(
                    '${l10n.applicationApplicant}: ${_lastName.text} ${_firstName.text}',
                  ),
                  Text(
                    l10n.applicationAttachedCount(
                      _attachments.length,
                      documents.length,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.applicationDemoWarning),

                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const Key('application-preview-button'),
                    onPressed: _openPreview,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Предпросмотр заявления'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    Key? key,
    bool required = false,
    bool phone = false,
    bool email = false,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      key: key,
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: phone
          ? TextInputType.phone
          : email
          ? TextInputType.emailAddress
          : TextInputType.text,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.length < 2) {
          return AppLocalizations.of(context)!.applicationRequired;
        }
        if (email &&
            text.isNotEmpty &&
            !RegExp(r'^.+@.+\..+$').hasMatch(text)) {
          return AppLocalizations.of(context)!.applicationInvalidEmail;
        }
        return null;
      },
    ),
  );

  void _openPreview() {
    if (!_validateApplication()) return;

    final l10n = AppLocalizations.of(context)!;

    if (_program == null) return;

    final fullName = [
      _lastName.text.trim(),
      _firstName.text.trim(),
      _middleName.text.trim(),
    ].where((part) => part.isNotEmpty).join(' ');

    final data = ApplicationPreviewData(
      university: AppConfig.admissionsUniversityName,
      rectorFullName: AppConfig.admissionsRectorName,
      fullName: fullName,
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      address: _address.text.trim(),
      educationLevel: _levelName(_level, l10n),
      programName: _program!,
      programCode: 'Код программы уточняется (демо)',
      studyMode: _studyModeName(_studyMode, l10n),
      fundingType: _fundingTypeName(_fundingType, l10n),
      applicationDate: DateTime.now(),
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApplicationPreviewScreen(data: data),
      ),
    );
  }

  Future<void> _continue(
    List<AdmissionDocument> documents,
    AppLocalizations l10n,
  ) async {
    if (_step == 0) {
      if (_program == null) {
        _showRequiredMessage(l10n);
        return;
      }
      setState(() => _step++);
      return;
    }
    if (_step == 1) {
      if (!_validateApplication()) return;
      setState(() => _step++);
      return;
    }
    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    if (!_validateApplication()) return;
    if (_submitting) return;
    setState(() => _submitting = true);
    final draft = ApplicantApplication(
      number: '',
      accessCode: '',
      educationLevel: _level,
      programName: _program!,
      address: _address.text.trim(),
      studyMode: _studyMode,
      fundingType: _fundingType,
      lastName: _lastName.text.trim(),
      firstName: _firstName.text.trim(),
      middleName: _middleName.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      status: ApplicationStatus.draft,
      history: const [],
      documents: documents
          .map(
            (d) => ApplicationDocument(
              documentId: d.id,
              demoFileName: _attachments[d.id],
            ),
          )
          .toList(),
    );
    final created = await ref.read(applicationRepositoryProvider).create(draft);
    if (!mounted) return;
    ref.read(recentApplicationsProvider.notifier).grant(created);
    setState(() => _submitting = false);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l10n.applicationCreated),
        content: SelectableText(
          '${l10n.applicationNumber}: ${created.number}\n${l10n.applicationAccessCode}: ${created.accessCode}\n\n${l10n.applicationSaveCode}',
        ),
        actions: [
          IconButton(
            onPressed: () => Clipboard.setData(
              ClipboardData(text: '${created.number}\n${created.accessCode}'),
            ),
            icon: const Icon(Icons.copy),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: Text(l10n.calendarClose),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement<void, void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ApplicationDetailsScreen(application: created),
                ),
              );
            },
            icon: const Icon(Icons.open_in_new),
            label: Text(l10n.applicationOpen),
          ),
        ],
      ),
    );
  }

  bool _validateApplication() {
    final l10n = AppLocalizations.of(context)!;
    final validFields = _formKey.currentState?.validate() ?? false;
    final validSelections =
        _program != null && _studyMode != null && _fundingType != null;

    if (!validFields || !validSelections) {
      _showRequiredMessage(l10n);
      return false;
    }
    return true;
  }

  void _showRequiredMessage(AppLocalizations l10n) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.applicationRequired)));
  }

  String _levelName(EducationLevel value, AppLocalizations l10n) =>
      switch (value) {
        EducationLevel.bachelor => l10n.levelBachelor,
        EducationLevel.master => l10n.levelMaster,
        EducationLevel.doctorate => l10n.levelDoctorate,
      };

  List<String> _demoPrograms(EducationLevel value, AppLocalizations l10n) =>
      switch (value) {
        EducationLevel.bachelor => [l10n.demoProgramBachelor],
        EducationLevel.master => [l10n.demoProgramMaster],
        EducationLevel.doctorate => [l10n.demoProgramDoctorate],
      };

  String _studyModeName(ApplicationStudyMode? mode, AppLocalizations l10n) {
    return switch (mode) {
      ApplicationStudyMode.fullTime => l10n.applicationFullTime,
      ApplicationStudyMode.partTime => l10n.applicationPartTime,
      null => '—',
    };
  }

  String _fundingTypeName(ApplicationFundingType? type, AppLocalizations l10n) {
    return switch (type) {
      ApplicationFundingType.grant => l10n.applicationGrant,
      ApplicationFundingType.paid => l10n.applicationPaid,
      null => '—',
    };
  }
}
