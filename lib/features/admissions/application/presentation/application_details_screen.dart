import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/application/application/application_providers.dart';
import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_study_options.dart';

class ApplicationDetailsScreen extends ConsumerStatefulWidget {
  const ApplicationDetailsScreen({required this.application, super.key});
  final ApplicantApplication application;
  @override
  ConsumerState<ApplicationDetailsScreen> createState() =>
      _ApplicationDetailsScreenState();
}

class _ApplicationDetailsScreenState
    extends ConsumerState<ApplicationDetailsScreen> {
  late ApplicantApplication application = widget.application;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: UniversalAppBar(title: Text(application.number)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${l10n.applicationStatus}: ${_status(application.status, l10n)}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (application.status == ApplicationStatus.preApproved)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.applicationPreApprovedNotice),
            ),
          const SizedBox(height: 16),

          Text('${l10n.applicationProgram}: ${application.programName}'),

          const SizedBox(height: 20),

          Text(
            l10n.applicationApplicant,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(l10n.applicationApplicant),
                  subtitle: Text(
                    [
                          application.lastName,
                          application.firstName,
                          application.middleName,
                        ]
                        .whereType<String>()
                        .where((value) => value.isNotEmpty)
                        .join(' '),
                  ),
                ),

                if (application.address.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(l10n.applicationAddress),
                    subtitle: Text(application.address),
                  ),

                if (application.studyMode != null)
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: Text(l10n.applicationStudyMode),
                    subtitle: Text(switch (application.studyMode!) {
                      ApplicationStudyMode.fullTime => l10n.applicationFullTime,
                      ApplicationStudyMode.partTime => l10n.applicationPartTime,
                    }),
                  ),

                if (application.fundingType != null)
                  ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(l10n.applicationFundingType),
                    subtitle: Text(switch (application.fundingType!) {
                      ApplicationFundingType.grant => l10n.applicationGrant,
                      ApplicationFundingType.paid => l10n.applicationPaid,
                    }),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text(
            l10n.applicationHistory,
            style: Theme.of(context).textTheme.titleMedium,
          ),

          for (final item in application.history)
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(_status(item.status, l10n)),
              subtitle: Text(
                '${DateFormat.yMd().add_Hm().format(item.changedAt)}${item.note == null ? '' : '\n${item.note}'}',
              ),
            ),
          Text(
            l10n.applicationStepDocuments,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final document in application.documents)
            Card(
              child: ListTile(
                title: Text(document.documentId),
                subtitle: Text(
                  '${document.demoFileName ?? l10n.applicationNoAttachment}${document.note == null ? '' : '\n${document.note}'}',
                ),
                trailing: document.needsRevision
                    ? IconButton(
                        tooltip: l10n.applicationReplaceDemo,
                        onPressed: () => _replace(document),
                        icon: const Icon(Icons.sync_problem),
                      )
                    : const Icon(Icons.lock_outline),
              ),
            ),
          if (application.status == ApplicationStatus.revisionRequired)
            FilledButton(
              onPressed: _resubmit,
              child: Text(l10n.applicationResubmit),
            ),
          if (!kReleaseMode) ...[
            const Divider(height: 32),
            Text(l10n.applicationDebugStatus),
            Wrap(
              spacing: 8,
              children: ApplicationStatus.values
                  .map(
                    (status) => ActionChip(
                      label: Text(_status(status, l10n)),
                      onPressed: () => _debugStatus(status),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _replace(ApplicationDocument document) async {
    application = await ref
        .read(applicationRepositoryProvider)
        .replaceDemoAttachment(
          application.number,
          document.documentId,
          'corrected_${document.documentId}.pdf',
        );
    if (mounted) setState(() {});
  }

  Future<void> _resubmit() async {
    application = await ref
        .read(applicationRepositoryProvider)
        .resubmit(application.number);
    if (mounted) setState(() {});
  }

  Future<void> _debugStatus(ApplicationStatus status) async {
    final target = application.documents.isEmpty
        ? <String>{}
        : {application.documents.first.documentId};
    application = await ref
        .read(applicationRepositoryProvider)
        .changeStatus(
          application.number,
          status,
          note: status == ApplicationStatus.revisionRequired
              ? 'Demo: replace the marked document'
              : null,
          revisionDocumentIds: target,
        );
    if (mounted) setState(() {});
  }

  String _status(ApplicationStatus value, AppLocalizations l10n) =>
      switch (value) {
        ApplicationStatus.draft => l10n.statusDraft,
        ApplicationStatus.submitted => l10n.statusSubmitted,
        ApplicationStatus.underReview => l10n.statusUnderReview,
        ApplicationStatus.revisionRequired => l10n.statusRevisionRequired,
        ApplicationStatus.preApproved => l10n.statusPreApproved,
        ApplicationStatus.rejected => l10n.statusRejected,
        ApplicationStatus.cancelled => l10n.statusCancelled,
      };
}
