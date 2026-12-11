import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_formatters.dart';

import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';


class SyllabusMaterialScreen extends StatelessWidget {
  const SyllabusMaterialScreen({
    required this.topic,
    required this.activityType,
    super.key,
  });

  final SyllabusTopic topic;
  final int activityType;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title =
        displaySyllabusText(topic.title) ?? l10n.studentUiStudyMaterial;
    final week = topic.weekFrom?.toString();
    final description = displaySyllabusText(topic.description) ?? '';
    final deadline = localizedDate(context, topic.deadline) ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.studentUiLessonMaterial)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          FloatingGlassDock.clearance(context),
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Pill(label: l10n.studentUiDemoMaterial, light: true),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.onPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(
                      label: studentSyllabusActivity(context, activityType),
                      light: true,
                    ),
                    if (week != null)
                      _Pill(label: l10n.studentUiWeekNumber(week), light: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _GlassSection(
            icon: Icons.auto_stories_outlined,
            title: l10n.studentUiAboutMaterial,
            child: Text(
              l10n.studentUiDemoMaterialDescription,
              style: _bodyStyle,
            ),
          ),
          _GlassSection(
            icon: Icons.flag_outlined,
            title: l10n.studentUiLessonGoals,
            child: Column(
              children: [
                _NumberedPoint(number: '01', text: l10n.studentUiGoalConcepts),
                _NumberedPoint(number: '02', text: l10n.studentUiGoalPractice),
                _NumberedPoint(
                  number: '03',
                  text: l10n.studentUiGoalDiscussion,
                ),
              ],
            ),
          ),
          _GlassSection(
            icon: Icons.article_outlined,
            title: l10n.studentUiNotes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.studentUiKeyIdea, style: _headingStyle),
                const SizedBox(height: 6),
                Text(l10n.studentUiTopicOverview(title), style: _bodyStyle),
                const SizedBox(height: 16),
                Text(l10n.studentUiMaterialGuideTitle, style: _headingStyle),
                const SizedBox(height: 6),
                Text(l10n.studentUiMaterialGuide, style: _bodyStyle),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(l10n.studentUiFromSyllabus, style: _headingStyle),
                  const SizedBox(height: 6),
                  Text(description, style: _bodyStyle),
                ],
              ],
            ),
          ),
          _GlassSection(
            icon: Icons.checklist_rounded,
            title: l10n.studentUiCheckYourself,
            child: Column(
              children: [
                _QuestionRow(number: '1', text: l10n.studentUiQuestionConcepts),
                _QuestionRow(number: '2', text: l10n.studentUiQuestionExample),
                _QuestionRow(number: '3', text: l10n.studentUiQuestionFurther),
              ],
            ),
          ),
          _GlassSection(
            icon: Icons.edit_note_rounded,
            title: l10n.studentUiAssignment,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.studentUiDemoAssignment, style: _bodyStyle),
                if (deadline.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Pill(label: l10n.studentUiDeadlineValue(deadline)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _bodyStyle = TextStyle(
  fontSize: 13,
  height: 1.55,
  color: AppColors.text,
);
const _headingStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w800,
  color: AppColors.primary,
);

class _GlassSection extends StatelessWidget {
  const _GlassSection({
    required this.icon,
    required this.title,
    required this.child,
  });
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.light = false});
  final String label;
  final bool light;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: light
          ? Colors.white.withValues(alpha: .17)
          : AppColors.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: light ? AppColors.onPrimary : AppColors.primary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _NumberedPoint extends StatelessWidget {
  const _NumberedPoint({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: _bodyStyle)),
      ],
    ),
  );
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.glassSurface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.glassBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$number.',
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: _bodyStyle)),
      ],
    ),
  );
}
