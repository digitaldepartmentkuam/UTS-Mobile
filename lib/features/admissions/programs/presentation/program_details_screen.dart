import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import '../../application/application/admissions_draft_providers.dart';
import '../../application/domain/admissions_draft.dart';
import '../../application/presentation/admission_notice_dialog.dart';
import '../application/program_providers.dart';
import '../domain/education_program.dart';
import 'program_widgets.dart';
import 'admissions_error.dart';

class ProgramDetailsScreen extends ConsumerWidget {
  const ProgramDetailsScreen({
    super.key,
    required this.programId,
    this.program,
  });
  final String programId;
  final EducationProgram? program;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final supplied = program;
    final details = supplied == null
        ? programDetailsProvider(programId)
        : catalogVariantProvider((
            course: supplied.courseId,
            year: supplied.academicYearId,
          ));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l.catalogAbout)),
      body: ref
          .watch(details)
          .when(
            loading: () => const AppStateView.loading(compact: false),
            error: (_, _) => AppStateView(
              compact: false,
              icon: Icons.error_outline,
              tone: AppStateTone.error,
              title: applicantServerError(context),
              actionLabel: l.retry,
              onAction: () => ref.invalidate(details),
            ),
            data: (value) => _ProgramContent(program: value),
          ),
    );
  }
}

class _ProgramContent extends ConsumerStatefulWidget {
  const _ProgramContent({required this.program});
  final EducationProgram program;
  @override
  ConsumerState<_ProgramContent> createState() => _ProgramContentState();
}

class _ProgramContentState extends ConsumerState<_ProgramContent> {
  bool _saving = false;
  EducationProgram get program => widget.program;

  Future<void> _apply() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final draft = await ref.read(admissionsDraftProvider.future);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final block = admissionApplyBlock(AppLocalizations.of(context)!, draft);
      if (block != null) {
        await showAdmissionNoticeDialog(
          context,
          title: block.title,
          message: block.message,
        );
        return;
      }
      await ref
          .read(admissionsDraftProvider.notifier)
          .selectProgram(DraftProgram.fromProgram(program));
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.admissionDraftSaveError,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              StudentGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: .08),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.school_outlined,
                              color: AppColors.primary,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              program.code,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        program.name.isEmpty ? l.catalogAbout : program.name,
                        style: const TextStyle(
                          fontSize: 25,
                          height: 1.25,
                          letterSpacing: -.5,
                          color: programText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ProgramBadge(
                            programLevel(context, program.educationLevel),
                          ),
                          if (_present(program.languageTrack))
                            ProgramBadge(program.languageTrack!),
                          if (_present(program.academicYear))
                            ProgramBadge(program.academicYear!),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving || (program.admissionId?.isEmpty ?? true)
                    ? null
                    : _apply,
                icon: const Icon(Icons.description_outlined),
                label: Text(switch (Localizations.localeOf(context)
                    .languageCode) {
                  'kk' => 'Өтінім беру',
                  'en' => 'Apply',
                  _ => 'Подать заявку',
                }),
              ),
              const SizedBox(height: 16),
              ProgramTuitionView(program: program),
              if (_present(program.description)) ...[
                const SizedBox(height: 16),
                ProgramSection(
                  title: l.catalogDescription,
                  icon: Icons.description_outlined,
                  child: Text(
                    program.description!,
                    style: const TextStyle(
                      color: programText,
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ProgramSection(
                title: l.catalogConditions,
                icon: Icons.fact_check_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_present(program.profileSubjects))
                      _InfoRow(
                        title: l.catalogSubjects,
                        value: programSubjects(
                          context,
                          program.profileSubjects!,
                        ),
                      ),
                    if (_present(program.examType))
                      _InfoRow(
                        title: l.catalogExam,
                        value: programExam(context, program.examType),
                      ),
                    if (_present(program.languageTrack))
                      _InfoRow(
                        title: l.catalogLanguage,
                        value: program.languageTrack!,
                      ),
                    if (_present(program.academicYear))
                      _InfoRow(
                        title: l.academicYear,
                        value: program.academicYear!,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      l.catalogScore,
                      style: const TextStyle(
                        color: programSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Score(title: l.catalogPaid, score: program.minScorePaid),
                    Divider(
                      height: 1,
                      color: programText.withValues(alpha: .07),
                    ),
                    _Score(title: l.catalogGrant, score: program.minScoreGrant),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l.catalogNote,
                style: const TextStyle(
                  color: programSecondary,
                  height: 1.5,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _present(String? value) =>
      value != null && value.trim().isNotEmpty && value.toUpperCase() != 'NONE';
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: programSecondary, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: programText, height: 1.4, fontSize: 14),
        ),
      ],
    ),
  );
}

class _Score extends StatelessWidget {
  const _Score({required this.title, required this.score});
  final String title;
  final double? score;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: programText,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          score == null
              ? '—'
              : score! % 1 == 0
              ? score!.toInt().toString()
              : '$score',
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}
