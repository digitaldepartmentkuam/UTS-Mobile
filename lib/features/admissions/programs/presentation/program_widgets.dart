import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import '../domain/education_program.dart';

const programText = AppColors.text;
const programSecondary = AppColors.textSecondary;

String programLevel(BuildContext context, String level) {
  final l = AppLocalizations.of(context)!;
  return switch (level.toLowerCase()) {
    'bachelor' => l.catalogBachelor,
    'master' => l.catalogMaster,
    'doctorate' || 'doctoral' || 'phd' => l.catalogDoctorate,
    _ => level,
  };
}

String programExam(BuildContext context, String code) {
  final l = AppLocalizations.of(context)!;
  return switch (code.trim().toLowerCase()) {
    'ent' || 'unt' => l.examEnt,
    'complex_testing' || 'ct' => l.examComplex,
    'creative' || 'creative_exam' => l.examCreative,
    'interview' => l.examInterview,
    'internal' || 'internal_exam' => l.examInternal,
    _ => code,
  };
}

String programSubjects(BuildContext context, String subjects) {
  final l = AppLocalizations.of(context)!;
  return subjects
      .split(RegExp(r'[,;]'))
      .map((subject) {
        final value = subject.trim();
        return switch (value.toLowerCase()) {
          'math' || 'mathematics' => l.subjectMathematics,
          'informatics' => l.subjectInformatics,
          'physics' => l.subjectPhysics,
          'chemistry' => l.subjectChemistry,
          'biology' => l.subjectBiology,
          'geography' => l.subjectGeography,
          'world_history' => l.subjectWorldHistory,
          'kazakhstan_history' ||
          'history_of_kazakhstan' => l.subjectKazakhstanHistory,
          'law' || 'fundamentals_of_law' => l.subjectLaw,
          'foreign_language' => l.subjectForeignLanguage,
          'english' || 'english_language' => l.subjectEnglish,
          'kazakh' || 'kazakh_language' => l.subjectKazakh,
          'russian' || 'russian_language' => l.subjectRussian,
          'kazakh_literature' => l.subjectKazakhLiterature,
          'russian_literature' => l.subjectRussianLiterature,
          _ => value,
        };
      })
      .where((value) => value.isNotEmpty)
      .join(' · ');
}

String tuitionAmount(BuildContext context, ProgramTuition tuition) {
  final amount = NumberFormat.decimalPattern(
    Localizations.localeOf(context).languageCode,
  ).format(tuition.amount);
  return '$amount ${tuition.currency == 'KZT' ? '₸' : tuition.currency}';
}

class ProgramBadge extends StatelessWidget {
  const ProgramBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
    ),
  );
}

class ProgramTuitionView extends StatelessWidget {
  const ProgramTuitionView({
    super.key,
    required this.program,
    this.compact = false,
  });
  final EducationProgram program;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final fees = program.tuitions;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.payments_outlined,
              size: 19,
              color: AppColors.primary,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                l.tuitionTitle,
                style: TextStyle(
                  color: compact ? programSecondary : programText,
                  fontSize: compact ? 12 : 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (fees.isEmpty)
          Text(
            l.tuitionUnavailable,
            style: const TextStyle(
              color: programSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        for (final fee in fees) ...[
          if (fee != fees.first) const SizedBox(height: 12),
          Text(
            tuitionAmount(context, fee),
            style: TextStyle(
              color: AppColors.primary,
              fontSize: compact ? 18 : 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -.4,
            ),
          ),
          if (fee.enrollmentTypeName.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              fee.enrollmentTypeName,
              style: const TextStyle(color: programSecondary, fontSize: 12),
            ),
          ],
        ],
        if (!compact && program.academicYear?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          Text(
            '${l.academicYear}: ${program.academicYear}',
            style: const TextStyle(color: programSecondary, fontSize: 12),
          ),
        ],
      ],
    );
    if (compact) return content;
    return StudentGlassCard(
      child: Padding(padding: const EdgeInsets.all(20), child: content),
    );
  }
}

class ProgramSection extends StatelessWidget {
  const ProgramSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: programText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}
