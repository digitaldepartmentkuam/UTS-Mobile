import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../programs/domain/education_program.dart';
import '../../programs/domain/programs_page.dart';
import '../application/admissions_draft_providers.dart';
import '../domain/admissions_draft.dart';
import 'admission_notice_dialog.dart';
import 'application_status_screen.dart';
import 'personal_card_editor.dart';
import '../../account/presentation/activation_screen.dart';
import '../../contacts/presentation/contacts_screen.dart';
import '../../presentation/applicant_card_metrics.dart';

int _stepsLeft(AdmissionsDraft draft) {
  var left = 0;
  if (!draft.contractReviewed) left++;
  if (draft.program?.admissionId == null) left++;
  if (!draft.card.isComplete) left++;
  return left;
}

/// The live Applications tab prepares a local draft; it never uses the legacy mock submit API.
class ApplicantApplicationsContent extends ConsumerStatefulWidget {
  const ApplicantApplicationsContent({super.key});
  @override
  ConsumerState<ApplicantApplicationsContent> createState() =>
      _ApplicantApplicationsContentState();
}

class _ApplicantApplicationsContentState
    extends ConsumerState<ApplicantApplicationsContent> {
  bool _saving = false;
  bool _refreshing = false;
  bool _statusArmed = false;
  bool _listVisible = false;

  Future<void> _resetDraft() async {
    if (_saving || _refreshing) return;

    final draft = ref.read(admissionsDraftProvider).asData?.value;
    if (draft == null || !draft.canResetDraft) return;

    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.admissionDraftClearQuestion),
        content: Text(l.admissionDraftClearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.admissionDraftCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.admissionDraftClear),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _saving || _refreshing) {
      return;
    }

    setState(() => _saving = true);

    try {
      await ref.read(admissionsDraftProvider.notifier).resetDraft();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.admissionDraftSaveError)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _editCard(AdmissionsDraft draft) async {
    if (_saving) return;
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ApplicantPersonalCardEditor(
          initialCard: draft.card,
          onSave: (card) async {
            if (_saving) throw StateError('Draft operation in progress');
            setState(() => _saving = true);
            try {
              await ref.read(admissionsDraftProvider.notifier).saveCard(card);
            } finally {
              if (mounted) setState(() => _saving = false);
            }
          },
        ),
      ),
    );
    if (mounted && saved == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.admissionDraftSaved)));
    }
  }

  Future<void> _selectProgram(DraftProgram program) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(admissionsDraftProvider.notifier).selectProgram(program);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.admissionDraftSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _previewContract(AdmissionsDraft draft) async {
    final l = context.l10n;
    final program = draft.program;
    final fullName = draft.card.fullName;

    final sample = lifecycleText(
      context,
      'Образец · № 000',
      'Үлгі · № 000',
      'Sample · No. 000',
    );

    final description = lifecycleText(
      context,
      'Университет оказывает образовательные услуги. '
          'Срок обучения и условия оплаты будут указаны '
          'в итоговом договоре.',
      'Университет білім беру қызметтерін көрсетеді. '
          'Оқу мерзімі мен төлем шарттары соңғы шартта көрсетіледі.',
      'The university provides educational services. '
          'The final agreement will specify the study period '
          'and payment terms.',
    );

    var reviewed = draft.contractReviewed;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : AppColors.background,
      constraints: const BoxConstraints(maxWidth: 700),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          final dark = theme.brightness == Brightness.dark;

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.description_outlined,
                          color: colors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.admissionPaidContract,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  StudentGlassCard(
                    color: dark ? colors.surfaceContainer : null,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sample,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 16),

                          Text(
                            description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                            ),
                          ),

                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 16),

                          Text(
                            l.applicationProgram,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),

                          const SizedBox(height: 8),

                          if (program != null) ...[
                            if (program.code.isNotEmpty) ...[
                              Text(
                                program.code,
                                style: TextStyle(
                                  color: colors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],

                            Text(
                              _programName(program),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            if (_programLanguage(program).isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                _programLanguage(program),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ] else
                            Text(
                              l.studentUiNotSpecified,
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),

                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 16),

                          Text(
                            l.applicationApplicant,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            fullName.isEmpty
                                ? l.studentUiNotSpecified
                                : fullName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  StudentGlassCard(
                    color: reviewed
                        ? colors.primaryContainer
                        : dark
                        ? colors.surfaceContainer
                        : null,
                    child: CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: colors.primary,
                      title: Text(
                        lifecycleText(
                          context,
                          'С договором ознакомлен(а)',
                          'Шартпен таныстым',
                          'I have read the agreement',
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: reviewed
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
                      ),
                      value: reviewed,
                      onChanged: (value) {
                        refresh(() => reviewed = value ?? false);
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: reviewed != draft.contractReviewed
                        ? () => Navigator.pop(sheetContext, reviewed)
                        : null,
                    child: Text(
                      lifecycleText(context, 'Сохранить', 'Сақтау', 'Save'),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: Text(l.admissionDraftClose),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (!mounted || confirmed == null || confirmed == draft.contractReviewed) {
      return;
    }

    setState(() => _saving = true);

    try {
      await ref
          .read(admissionsDraftProvider.notifier)
          .setContractReviewed(confirmed);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.admissionDraftSaveError)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _summary(AdmissionsDraft draft) async {
    final l = context.l10n;
    final archive = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      constraints: const BoxConstraints(maxWidth: 700),
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.admissionSendApplication,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                draft.pending == null
                    ? l.admissionDraftSendingPending
                    : l.admissionPending,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              StudentGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ReadinessRow(
                        ready: draft.program?.admissionId != null,
                        label: l.admissionDraftChecklistProgram,
                      ),
                      if (draft.program != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 32, bottom: 12),
                          child: Text(draft.program!.label),
                        ),
                      _ReadinessRow(
                        ready: draft.card.isComplete,
                        label: l.admissionDraftChecklistCard,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 32, bottom: 12),
                        child: Text(
                          l.admissionDraftProgress(draft.card.completedCount),
                        ),
                      ),
                      _ReadinessRow(
                        ready: draft.contractReviewed,
                        label: l.admissionPaidContract,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              FilledButton(
                key: const Key('admission-draft-send-disabled'),
                onPressed: draft.canSubmit
                    ? () => Navigator.pop(context, true)
                    : null,
                child: Text(l.admissionSendApplication),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.admissionDraftClose),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || archive != true || _saving) return;
    await _submit();
  }

  String _error(Object? failure) => admissionFailureText(context.l10n, failure);

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(admissionsDraftProvider.notifier).submit();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_error(e)),
            action: SnackBarAction(
              label: context.l10n.retry,
              onPressed: () =>
                  _summary(ref.read(admissionsDraftProvider).requireValue),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _status(ServerApplication entry) =>
      admissionStatusLabel(context.l10n, entry.status);

  Future<void> _showApplication(ServerApplication saved) async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ApplicationStatusScreen(number: saved.number),
      ),
    );
    if (!mounted) return;
    if (action == 'contacts') {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ContactsScreen()));
    }
    if (action == 'edit') {
      try {
        await ref.read(admissionsDraftProvider.notifier).reopen();
        if (mounted) {
          await _editCard(ref.read(admissionsDraftProvider).requireValue);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(_error(e))));
        }
      }
    }
  }

  String _programLanguage(DraftProgram program) {
    final l = context.l10n;

    return switch (program.languageTrack?.trim().toLowerCase()) {
      'kazakh' || 'kk' => l.admissionDraftKazakh,
      'russian' || 'ru' => l.admissionDraftRussian,
      'english' || 'en' => l.admissionDraftEnglish,
      _ => program.languageTrack ?? '',
    };
  }

  String _programName(DraftProgram program) {
    return program.name
        .replaceFirst(
          RegExp(r'\s*\((Kazakh|Russian|English)\)\s*$', caseSensitive: false),
          '',
        )
        .trim();
  }

  Future<void> _chooseProgram(AdmissionsDraft draft) async {
    final l = context.l10n;
    var lastPage = 1;

    final selected = await showModalBottomSheet<DraftProgram>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      constraints: const BoxConstraints(maxWidth: 700),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.applicationProgram,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final choices = <String, DraftProgram>{
                          if (draft.program != null)
                            draft.program!.key: draft.program!,
                        };

                        AsyncValue<ProgramsPage>? latest;

                        for (var page = 1; page <= lastPage; page++) {
                          latest = ref.watch(
                            admissionsDraftProgramsProvider(page),
                          );

                          for (final program
                              in latest?.value?.items ?? <EducationProgram>[]) {
                            if (program.admissionId == null ||
                                program.admissionId!.isEmpty) {
                              continue;
                            }

                            final item = DraftProgram.fromProgram(program);

                            choices[item.key] = item;
                          }
                        }

                        return ListView(
                          padding: const EdgeInsets.only(bottom: 12),
                          children: [
                            for (final item in choices.values) ...[
                              _ProgramSelectionCard(
                                code: item.code,
                                name: _programName(item),
                                language: _programLanguage(item),
                                selected: item.key == draft.program?.key,
                                onTap: () => Navigator.pop(sheetContext, item),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (latest?.isLoading == true)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              )
                            else if (latest?.hasError == true) ...[
                              Text(l.admissionDraftProgramsError),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () => ref.invalidate(
                                  admissionsDraftProgramsProvider(lastPage),
                                ),
                                child: Text(l.retry),
                              ),
                            ] else if (latest?.value?.hasMore == true)
                              OutlinedButton(
                                key: const Key('admission-draft-more-programs'),
                                onPressed: () => refresh(() => lastPage++),
                                child: Text(l.admissionDraftMorePrograms),
                              )
                            else if (choices.isEmpty)
                              Text(l.admissionDraftProgramsEmpty),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: Text(l.admissionDraftClose),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (mounted && selected != null) {
      await _selectProgram(selected);
    }
  }

  Future<void> _refreshStoredApplications({bool reportError = true}) async {
    final current = ref.read(admissionsDraftProvider).asData?.value;
    if (current == null || current.history.isEmpty || _saving || _refreshing) {
      return;
    }
    setState(() => _refreshing = true);
    Object? failure;
    try {
      for (final number in [
        for (final entry in current.history) entry.number,
      ]) {
        await ref.read(admissionsDraftProvider.notifier).refresh(number);
      }
    } catch (error) {
      failure = error;
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
    if (!mounted || failure == null || !reportError) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_error(failure)),
        action: SnackBarAction(
          label: context.l10n.retry,
          onPressed: _refreshStoredApplications,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final visible = Visibility.of(context);
    _listVisible = visible;
    final draftState = ref.watch(admissionsDraftProvider);
    final hasHistory = draftState.asData?.value.history.isNotEmpty ?? false;
    if (!visible) {
      _statusArmed = false;
    } else if (hasHistory && !_statusArmed) {
      _statusArmed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_listVisible) {
          _statusArmed = false;
          return;
        }
        _refreshStoredApplications(reportError: false);
      });
    }
    return draftState.when(
      loading: () => const AppStateView.loading(),
      error: (_, _) => AppStateView(
        compact: false,
        icon: Icons.lock_outline,
        tone: AppStateTone.error,
        title: l.admissionDraftLoadError,
        actionLabel: l.retry,
        onAction: () => ref.invalidate(admissionsDraftProvider),
      ),
      data: (draft) => RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refreshStoredApplications,
        child: ListView(
          key: const PageStorageKey('applicant-applications-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (draft.showDraftForm) ...[
                      Text(
                        l.admissionDraftHeading,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ActivationScreen(),
                        ),
                      ),
                      child: Text(
                        lifecycleText(
                          context,
                          'У меня есть код активации',
                          'Менде белсендіру коды бар',
                          'I have an activation code',
                        ),
                      ),
                    ),
                    if (draft.legacy) Text(l.admissionLegacy),
                    if (_saving || _refreshing) const LinearProgressIndicator(),
                    if (draft.showDraftForm) ...[
                      _DraftActionCard(
                        key: const Key('admission-contract-card'),
                        icon: draft.contractReviewed
                            ? Icons.check_circle_outline_rounded
                            : Icons.article_outlined,
                        done: draft.contractReviewed,
                        title: l.admissionPaidContract,
                        subtitle: draft.contractReviewed
                            ? l.admissionContractDone
                            : l.admissionContractPrompt,
                        highlightSubtitle: draft.contractReviewed,
                        onTap: _saving || !draft.editable
                            ? null
                            : () => _previewContract(draft),
                      ),
                      const SizedBox(height: 8),
                      _DraftActionCard(
                        key: const Key('admission-program-card'),
                        icon: draft.program?.admissionId == null
                            ? Icons.school_outlined
                            : Icons.check_circle_outline_rounded,
                        done: draft.program?.admissionId != null,
                        title: l.applicationProgram,
                        subtitle: draft.program?.label,
                        onTap: _saving || !draft.editable
                            ? null
                            : () => _chooseProgram(draft),
                      ),
                      const SizedBox(height: 8),
                      _DraftActionCard(
                        key: const Key('admission-personal-card'),
                        icon: draft.card.isComplete
                            ? Icons.check_circle_outline_rounded
                            : Icons.badge_outlined,
                        done: draft.card.isComplete,
                        title: l.admissionPersonalCard,
                        subtitle: draft.card.isComplete
                            ? l.admissionFormFilled
                            : l.admissionFieldsLeft(draft.card.remainingCount),
                        highlightSubtitle: draft.card.isComplete,
                        onTap: _saving || !draft.editable
                            ? null
                            : () => _editCard(draft),
                        progress: draft.card.completionProgress,
                      ),
                      const SizedBox(height: 8),
                      _DraftActionCard(
                        key: const Key('admission-send-card'),
                        icon: draft.hasSubmittedApplication
                            ? Icons.check_circle_outline_rounded
                            : Icons.send_outlined,
                        done: draft.hasSubmittedApplication,
                        title: l.admissionSendApplication,
                        subtitle: draft.hasSubmittedApplication
                            ? l.admissionApplicationSent
                            : l.admissionStepsLeft(_stepsLeft(draft)),
                        highlightSubtitle: draft.hasSubmittedApplication,
                        onTap: _saving
                            ? null
                            : () {
                                if (draft.hasSubmittedApplication) {
                                  showAdmissionNoticeDialog(
                                    context,
                                    title: l.admissionAlreadyCreatedTitle,
                                    message: l.admissionAlreadyCreatedBody,
                                  );
                                  return;
                                }
                                _summary(draft);
                              },
                      ),
                      if (draft.canResetDraft) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('admission-reset-draft'),
                          onPressed: _saving || _refreshing
                              ? null
                              : _resetDraft,
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: Text(l.admissionDraftClear),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),
                    Text(
                      l.admissionApplicationsHistory,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (draft.history.isEmpty)
                      Text(
                        l.admissionApplicationsHistoryEmpty,
                        style: const TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      for (final (index, entry) in draft.history.indexed) ...[
                        if (index > 0) const SizedBox(height: 12),
                        _DraftActionCard(
                          key: ValueKey('application-${entry.number}'),
                          uniform: false,
                          icon: admissionStatusIcon(entry.status),
                          tone: admissionVisualTone(entry.status),
                          title: entry.program,
                          subtitle: _status(entry),
                          onTap: () => _showApplication(entry),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftActionCard extends StatelessWidget {
  const _DraftActionCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.progress,
    this.done = false,
    this.highlightSubtitle = false,
    this.tone,
    this.uniform = true,
  });
  final IconData icon;
  final bool done;
  final bool highlightSubtitle;
  final AdmissionVisualTone? tone;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final double? progress;
  final bool uniform;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final accent = tone == null
        ? (done ? AppColors.success : AppColors.primary)
        : admissionStatusAccent(tone!);
    final badge = tone != null
        ? admissionStatusContainer(tone!)
        : done
        ? AppColors.successContainer
        : accent.withValues(alpha: .08);
    final subtitleStyle = TextStyle(
      fontSize: 12,
      height: 1.3,
      color: tone != null
          ? accent
          : highlightSubtitle
          ? AppColors.success
          : AppColors.textSecondary,
    );
    return StudentGlassCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: SizedBox(
          height: applicantCardBodyHeight(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: badge,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      if (uniform) ...[
                        const SizedBox(height: 2),
                        SizedBox(
                          height: scaler.scale(12) * 1.3,
                          child: subtitle == null
                              ? null
                              : Text(
                                  subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: subtitleStyle,
                                ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 2,
                          child: progress == null
                              ? null
                              : LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 2,
                                  borderRadius: BorderRadius.circular(4),
                                  color: accent,
                                  backgroundColor: accent.withValues(
                                    alpha: .16,
                                  ),
                                ),
                        ),
                      ] else ...[
                        if (subtitle case final text?) ...[
                          const SizedBox(height: 2),
                          Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtitleStyle,
                          ),
                        ],
                        if (progress != null) ...[
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: progress,
                            minHeight: 2,
                            borderRadius: BorderRadius.circular(4),
                            color: accent,
                            backgroundColor: accent.withValues(alpha: .16),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({required this.ready, required this.label});
  final bool ready;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          ready
              ? Icons.check_circle_outline_rounded
              : Icons.radio_button_unchecked,
          color: ready ? AppColors.success : AppColors.textSecondary,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (!ready)
                Text(
                  context.l10n.admissionDraftNotReady,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProgramSelectionCard extends StatelessWidget {
  const _ProgramSelectionCard({
    required this.code,
    required this.name,
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String name;
  final String language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    return StudentGlassCard(
      color: selected
          ? colors.primaryContainer
          : dark
          ? colors.surfaceContainer
          : null,
      borderColor: selected ? colors.primary : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.school_outlined,
                  color: colors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (code.isNotEmpty) ...[
                      Text(
                        code,
                        style: TextStyle(
                          color: colors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      name,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (language.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        language,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? colors.primary : colors.outline,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
