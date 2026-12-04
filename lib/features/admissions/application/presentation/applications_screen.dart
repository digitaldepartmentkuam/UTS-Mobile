import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/admissions/application/application/application_providers.dart';
import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';

import 'application_details_screen.dart';
import 'application_form_screen.dart';

class ApplicationsScreen extends ConsumerStatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  ConsumerState<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends ConsumerState<ApplicationsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _code = TextEditingController();
  bool _obscureCode = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final recent = ref.watch(recentApplicationsProvider);
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.applicationSectionTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  l10n.applicationSectionDescription,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                _ModeNotice(l10n: l10n),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('application-create-button'),
                  onPressed: kReleaseMode ? null : _openForm,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(l10n.applicationCreate),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.applicationCheck,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: const Key('application-number-field'),
                            controller: _number,
                            enabled: !kReleaseMode && !_loading,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: l10n.applicationNumber,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? l10n.applicationRequired
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('application-code-field'),
                            controller: _code,
                            enabled: !kReleaseMode && !_loading,
                            obscureText: _obscureCode,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: l10n.applicationAccessCode,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                tooltip: _obscureCode
                                    ? l10n.applicationShowCode
                                    : l10n.applicationHideCode,
                                onPressed: kReleaseMode
                                    ? null
                                    : () => setState(
                                        () => _obscureCode = !_obscureCode,
                                      ),
                                icon: Icon(
                                  _obscureCode
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? l10n.applicationRequired
                                : null,
                            onFieldSubmitted: (_) => _access(),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                _error!,
                                key: const Key('application-access-error'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            key: const Key('application-check-button'),
                            onPressed: kReleaseMode || _loading
                                ? null
                                : _access,
                            icon: _loading
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.manage_search),
                            label: Text(
                              _loading
                                  ? l10n.applicationChecking
                                  : l10n.applicationCheck,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  l10n.applicationRecentTitle,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (recent.isEmpty)
                  _EmptyRecent(message: l10n.applicationRecentEmpty)
                else
                  for (final application in recent)
                    _RecentApplicationCard(
                      application: application,
                      onOpen: () => _openDetails(application),
                    ),
                const SizedBox(height: 16),
                _DocumentsCard(onOpen: _openDocuments),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openForm() => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => const ApplicationFormScreen()),
  );

  Future<void> _access() async {
    if (_loading || kReleaseMode || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(applicationRepositoryProvider)
        .access(_number.text, _code.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result == null) {
      setState(
        () => _error = AppLocalizations.of(context)!.applicationNotFound,
      );
      return;
    }
    ref.read(recentApplicationsProvider.notifier).grant(result);
    _code.clear();
    await _openDetails(result);
  }

  Future<void> _openDetails(ApplicantApplication application) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ApplicationDetailsScreen(application: application),
    ),
  );

  Future<void> _openDocuments() => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => const DocumentsScreen()),
  );
}

class _DocumentsCard extends StatelessWidget {
  const _DocumentsCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      key: const Key('required-documents-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.description_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.applicationDocumentsTitle,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(l10n.applicationDocumentsDescription),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('open-required-documents-button'),
              onPressed: onOpen,
              icon: const Icon(Icons.list_alt_outlined),
              label: Text(l10n.applicationDocumentsOpen),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeNotice extends StatelessWidget {
  const _ModeNotice({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: kReleaseMode
        ? Theme.of(context).colorScheme.errorContainer
        : Theme.of(context).colorScheme.tertiaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kReleaseMode ? Icons.block_outlined : Icons.science_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!kReleaseMode)
                  const Text(
                    'DEMO',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                Text(
                  kReleaseMode
                      ? l10n.applicationReleaseUnavailable
                      : l10n.applicationDemoWarning,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyRecent extends StatelessWidget {
  const _EmptyRecent({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.history_outlined),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}

class _RecentApplicationCard extends StatelessWidget {
  const _RecentApplicationCard({
    required this.application,
    required this.onOpen,
  });
  final ApplicantApplication application;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final createdAt = application.history.isEmpty
        ? null
        : application.history.first.changedAt;
    return Card(
      key: ValueKey('recent-${application.number}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          application.number,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(application.programName),
              Text(
                '${l10n.applicationStatus}: '
                '${_status(application.status, l10n)}',
              ),
              if (createdAt != null)
                Text(
                  '${l10n.applicationCreatedAt}: '
                  '${DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(createdAt)}',
                ),
            ],
          ),
        ),
        trailing: IconButton(
          tooltip: l10n.applicationOpen,
          onPressed: onOpen,
          icon: const Icon(Icons.chevron_right),
        ),
        onTap: onOpen,
      ),
    );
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
