import 'package:flutter_application_1/l10n/student_localizations.dart';

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../application/syllabus_providers.dart';
import '../domain/syllabus_enrollment_view.dart';
import '../domain/syllabus_failure.dart';
import '../domain/syllabus_json.dart';
import '../domain/syllabus_models.dart';
import 'syllabus_material_screen.dart';

const _cream = Color(0xFFF4F2ED);

class SyllabusDetailsScreen extends ConsumerWidget {
  const SyllabusDetailsScreen({
    required this.syllabusId,
    required this.subject,
    this.enrollmentTypeId,
    super.key,
  });

  final String syllabusId;
  final String subject;
  final String? enrollmentTypeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syllabusDetailsProvider(syllabusId));
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: _cream,
        surfaceTintColor: Colors.transparent,
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorState(
          failure: error is SyllabusFailure
              ? error
              : const SyllabusFailure(SyllabusFailureKind.unknown),
          onRetry: () => ref.invalidate(syllabusDetailsProvider(syllabusId)),
        ),
        data: (details) => _SyllabusContent(
          subject: subject,
          syllabus: details,
          view: SyllabusEnrollmentView.resolved(details, enrollmentTypeId),
        ),
      ),
    );
  }
}

class _SyllabusContent extends StatelessWidget {
  const _SyllabusContent({
    required this.subject,
    required this.syllabus,
    required this.view,
  });

  final String subject;
  final SyllabusDetails syllabus;
  final SyllabusEnrollmentView view;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        _DocumentHeader(subject: subject, syllabus: syllabus, view: view),
        _SectionCard(
          number: 1,
          title: context.studentL10n.studentUiGeneralInfo,
          icon: Icons.info_outline_rounded,
          child: _GeneralInfo(syllabus: syllabus),
        ),
        _SectionCard(
          number: 2,
          title: context.studentL10n.studentUiCurriculumExtract,
          icon: Icons.view_list_outlined,
          child: _listOrEmpty(
            view.planEntries,
            (entry) => _PlanEntryTile(entry: entry),
          ),
        ),
        _SectionCard(
          number: 3,
          title: context.studentL10n.studentUiTeachers,
          icon: Icons.people_outline_rounded,
          child: _listOrEmpty(
            syllabus.instructors,
            (person) => _SubCard(
              title: person.fullName ?? context.studentL10n.studentUiTeacher,
              subtitle: person.role == 0
                  ? context.studentL10n.studentUiSyllabusAuthor
                  : context.studentL10n.studentUiTeacher,
              icon: Icons.person_outline_rounded,
            ),
          ),
        ),
        _SectionCard(
          number: 4,
          title: context.studentL10n.studentUiLearningOutcomes,
          icon: Icons.flag_outlined,
          child: _listOrEmpty(
            syllabus.outcomes,
            (outcome) => _SubCard(
              title:
                  outcome.code ?? context.studentL10n.studentUiLearningOutcome,
              subtitle: outcome.description ?? '',
              icon: Icons.check_circle_outline_rounded,
            ),
          ),
        ),
        _SectionCard(
          number: 5,
          title: context.studentL10n.studentUiAssessment,
          icon: Icons.assessment_outlined,
          child: _listOrEmpty(
            syllabus.assessments,
            (item) => _assessmentTile(context, item),
          ),
        ),
        _SectionCard(
          number: 6,
          title: context.studentL10n.studentUiLiterature,
          icon: Icons.local_library_outlined,
          child: _listOrEmpty(
            syllabus.literature,
            (book) => _SubCard(
              title: _literatureTypeLabel(context, book.type),
              subtitle: book.citation ?? book.title ?? '',
              icon: Icons.menu_book_outlined,
            ),
          ),
        ),
        _SectionCard(
          number: 7,
          title: context.studentL10n.studentUiExtraInfo,
          icon: Icons.notes_rounded,
          child: _ExtraInfo(syllabus: syllabus),
        ),
        _SectionCard(
          number: 8,
          title: context.studentL10n.studentUiTopicPlan,
          icon: Icons.topic_outlined,
          child: _TopicSection(view: view),
        ),
      ],
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({
    required this.subject,
    required this.syllabus,
    required this.view,
  });

  final String subject;
  final SyllabusDetails syllabus;
  final SyllabusEnrollmentView view;

  @override
  Widget build(BuildContext context) {
    final authors = syllabus.instructors
        .map((person) => person.fullName)
        .whereType<String>()
        .join(', ');
    final semesters =
        view.planEntries
            .map((entry) => entry.semester)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort(_compareSemesters);
    final semesterLabel = semesters.isEmpty ? null : semesters.join(', ');
    final credits = syllabus.credits;
    final version = syllabus.version;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x241F6E77),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.studentL10n.studentUiSyllabusHeading,
            style: TextStyle(
              color: Color(0xCFF7FBFC),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subject,
            style: const TextStyle(
              color: Color(0xFFF7FBFC),
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (credits != null)
                _HeaderPill(studentCredits(context, credits)),
              if (semesterLabel != null)
                _HeaderPill(
                  context.studentL10n.studentUiSemesterHeader(semesterLabel),
                ),
              if (version != null)
                _HeaderPill(context.studentL10n.studentUiVersionValue(version)),
            ],
          ),
          if (authors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              authors,
              style: const TextStyle(
                color: Color(0xE6F7FBFC),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

int _compareSemesters(String a, String b) =>
    (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0);

class _HeaderPill extends StatelessWidget {
  const _HeaderPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFFF7FBFC),
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Стеклянная обёртка для ExpansionTile. Заливка и рамка рисуются через Material:
/// ListTile внутри ExpansionTile не должен находиться под DecoratedBox с цветом,
/// иначе Flutter выбрасывает assert про невидимый фон/ink.
class _GlassTile extends StatelessWidget {
  const _GlassTile({
    required this.child,
    required this.color,
    required this.borderRadius,
    this.borderColor,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final BorderRadius borderRadius;
  final Color? borderColor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!),
      ),
      child: child,
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.number,
    required this.title,
    required this.icon,
    required this.child,
  });
  final int number;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D000000),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: _GlassTile(
          color: Colors.white.withValues(alpha: .58),
          borderRadius: BorderRadius.circular(20),
          borderColor: Colors.white.withValues(alpha: .85),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            title: Text(
              '$number. $title',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111111),
              ),
            ),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .55,
                ),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GeneralInfo extends StatelessWidget {
  const _GeneralInfo({required this.syllabus});
  final SyllabusDetails syllabus;

  @override
  Widget build(BuildContext context) {
    final facts = <(String, String)>[
      if (syllabus.credits case final value?)
        (context.studentL10n.studentUiCredits, value),
      if (_languageLabel(context, syllabus.languageTrack) case final value?)
        (context.studentL10n.studentUiLanguageOfInstruction, value),
      if (_deliveryLabel(context, syllabus.deliveryFormat) case final value?)
        (context.studentL10n.studentUiDeliveryFormat, value),
      if (_statusLabel(context, syllabus.status) case final value?)
        (context.studentL10n.studentUiStatus, value),
      if (syllabus.version case final value?)
        (context.studentL10n.studentUiVersion, value),
    ];
    final relations = <(String, String)>[
      if (syllabus.prerequisites case final value?)
        (context.studentL10n.studentUiPrerequisites, value),
      if (syllabus.postRequisites case final value?)
        (context.studentL10n.studentUiPostrequisites, value),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FactGrid(items: facts),
        _TextFieldBlock(
          title: context.studentL10n.studentUiCourseAim,
          text: syllabus.courseAim,
        ),
        _TextFieldBlock(
          title: context.studentL10n.studentUiCourseDescription,
          text: syllabus.description,
        ),
        _FactGrid(items: relations),
      ],
    );
  }
}

class _ExtraInfo extends StatelessWidget {
  const _ExtraInfo({required this.syllabus});
  final SyllabusDetails syllabus;

  @override
  Widget build(BuildContext context) {
    final blocks = <(String, String?)>[
      (context.studentL10n.studentUiCompetencies, syllabus.competencies),
      (
        context.studentL10n.studentUiAssessmentMethods,
        syllabus.assessmentMethods,
      ),
      (
        context.studentL10n.studentUiResearchTasks,
        syllabus.researchSkillsTasks,
      ),
      (
        context.studentL10n.studentUiTeachingApproaches,
        syllabus.teachingApproaches,
      ),
      (context.studentL10n.studentUiSpecialNeeds, syllabus.specialNeedsSupport),
      (context.studentL10n.studentUiCoursePolicy, syllabus.coursePolicy),
    ];
    final present = blocks.where((block) => block.$2 != null).toList();
    if (present.isEmpty) return const _EmptyText();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, text) in present)
          _TextFieldBlock(title: title, text: text),
      ],
    );
  }
}

class _PlanEntryTile extends StatelessWidget {
  const _PlanEntryTile({required this.entry});
  final SyllabusPlanEntry entry;

  @override
  Widget build(BuildContext context) {
    final yearAndSemester = [
      if (entry.courseYear case final year?)
        context.studentL10n.studentUiYearNumber(
          studentNumericText(context, year),
        ),
      if (entry.semester case final semester?)
        studentSemesterName(context, semester),
    ].join(' · ');
    final control = entry.controlFormLabel;
    return _GlassTile(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(16),
      borderColor: Colors.white.withValues(alpha: .85),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        leading: const Icon(
          Icons.calendar_month_outlined,
          size: 18,
          color: AppColors.primary,
        ),
        title: Text(
          yearAndSemester.isEmpty
              ? context.studentL10n.studentUiExtract
              : yearAndSemester,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        subtitle: control == null
            ? null
            : Text(
                context.studentL10n.studentUiAssessmentForm(control),
                style: const TextStyle(fontSize: 11),
              ),
        children: [
          _FactGrid(
            items: [
              if (entry.lectureHours case final value?)
                (context.studentL10n.studentUiLectures, _hours(context, value)),
              if (entry.practiceHours case final value?)
                (context.studentL10n.studentUiPractice, _hours(context, value)),
              if (entry.labHours case final value?)
                (context.studentL10n.studentUiLabs, _hours(context, value)),
              if (entry.sropHours case final value?)
                (
                  context.studentL10n.studentUiIndependentWithTeacher,
                  _hours(context, value),
                ),
              if (entry.sroHours case final value?)
                (
                  context.studentL10n.studentUiIndependentStudy,
                  _hours(context, value),
                ),
              if (entry.maxHours case final value?)
                (
                  context.studentL10n.studentUiTotalHours,
                  _hours(context, value),
                ),
              if (entry.maxTotalPoints case final value?)
                (
                  context.studentL10n.studentUiMaxPoints,
                  studentNumber(context, value),
                ),
              if (entry.credits case final value?)
                (
                  context.studentL10n.studentUiCredits,
                  studentNumber(context, value),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopicSection extends StatelessWidget {
  const _TopicSection({required this.view});
  final SyllabusEnrollmentView view;

  @override
  Widget build(BuildContext context) {
    if (view.topics.isEmpty) return const _EmptyText();
    final groups = <int, List<SyllabusTopicPlan>>{};
    for (final plan in view.topics) {
      groups.putIfAbsent(plan.topic.activityType ?? -1, () => []).add(plan);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.entries)
          _TopicGroup(
            title: _activityName(context, group.key),
            plans: group.value,
          ),
      ],
    );
  }
}

String _activityName(BuildContext context, int activityType) =>
    switch (activityType) {
      0 => context.studentL10n.studentUiLectures,
      1 => context.studentL10n.studentUiPracticalClasses,
      2 => context.studentL10n.studentUiLaboratoryClasses,
      3 => context.studentL10n.studentUiIndependentWork,
      4 => context.studentL10n.studentUiTeacherGuidedWork,
      _ => context.studentL10n.studentUiOtherClasses,
    };

class _TopicGroup extends StatelessWidget {
  const _TopicGroup({required this.title, required this.plans});
  final String title;
  final List<SyllabusTopicPlan> plans;

  @override
  Widget build(BuildContext context) => _GlassTile(
    margin: const EdgeInsets.only(bottom: 10),
    color: const Color(0xFFF7F7F5),
    borderRadius: BorderRadius.circular(18),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      iconColor: AppColors.primary,
      collapsedIconColor: const Color(0x99111111),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        context.studentL10n.studentUiSectionCount(plans.length),
        style: const TextStyle(fontSize: 11),
      ),
      children: [for (final plan in plans) _TopicTile(plan: plan)],
    ),
  );
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.plan});
  final SyllabusTopicPlan plan;

  @override
  Widget build(BuildContext context) {
    final topic = plan.topic;
    final week = _weekLabel(context, topic.weekFrom, topic.weekTo);
    final deadline = studentSyllabusDate(context, topic.deadline);
    final facts = <(String, String)>[
      if (topic.methodName case final value?)
        (context.studentL10n.studentUiTeachingMethod, value),
      if (deadline != null) (context.studentL10n.studentUiDeadline, deadline),
      if (topic.deliverableForm case final value?)
        (context.studentL10n.studentUiSubmissionFormat, value),
      for (final allocation in plan.allocations) ...[
        if (allocation.hours case final value?)
          (context.studentL10n.studentUiHours, _hours(context, value)),
        if (allocation.maxPoints case final value?)
          (
            context.studentL10n.studentUiMaxPoints,
            studentNumber(context, value),
          ),
      ],
    ];
    return _GlassTile(
      margin: const EdgeInsets.only(bottom: 6),
      color: Colors.white.withValues(alpha: .64),
      borderRadius: BorderRadius.circular(14),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 10),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Text(
          topic.title ?? context.studentL10n.studentUiUntitledTopic,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        subtitle: week == null
            ? null
            : Text(
                week,
                style: const TextStyle(fontSize: 11, color: AppColors.primary),
              ),
        children: [
          if (topic.description case final text?)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SelectableText(
                text,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
            ),
          _FactGrid(items: facts),
          if (topic.resourceUrl case final url?) ...[
            _MiniHeading(context.studentL10n.studentUiResource),
            _LinkRow(
              title: context.studentL10n.studentUiTopicMaterial,
              url: url,
            ),
          ],
          if (topic.literatureLinks.isNotEmpty) ...[
            _MiniHeading(context.studentL10n.studentUiLiterature),
            for (final link in topic.literatureLinks)
              _LinkRow(title: link.label, url: link.url),
          ],
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SyllabusMaterialScreen(
                    topic: topic,
                    activityType: topic.activityType ?? -1,
                  ),
                ),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: Text(context.studentL10n.studentUiOpenMaterial),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniHeading extends StatelessWidget {
  const _MiniHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: Color(0x99111111),
      ),
    ),
  );
}

/// Ссылка с безопасной обработкой: открывается только http/https, иначе показана как текст.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, required this.url});

  final String title;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final uri = safeWebUri(url);
    final color = uri == null ? const Color(0xB3111111) : AppColors.primary;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            uri == null ? Icons.link_off_rounded : Icons.open_in_new_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (uri == null && url != null)
                  Text(
                    url!,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: Color(0x99111111),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: uri == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openLink(context, uri),
              child: content,
            ),
    );
  }
}

Future<void> _openLink(BuildContext context, Uri uri) async {
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) throw StateError('launchUrl returned false');
  } catch (error, stackTrace) {
    debugPrint('SYLLABUS link open failed: ${error.runtimeType}');
    debugPrintStack(stackTrace: stackTrace, label: 'SYLLABUS link');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.studentL10n.studentUiLinkFailed)),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.failure, required this.onRetry});

  final SyllabusFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.menu_book_outlined,
            size: 44,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            _failureMessage(context, failure),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(context.studentL10n.studentUiRetry),
          ),
        ],
      ),
    ),
  );
}

String _failureMessage(
  BuildContext context,
  SyllabusFailure failure,
) => switch (failure.kind) {
  SyllabusFailureKind.unauthorized =>
    context.studentL10n.studentUiSyllabusExpired,
  SyllabusFailureKind.forbidden =>
    context.studentL10n.studentUiSyllabusForbidden,
  SyllabusFailureKind.notFound => context.studentL10n.studentUiSyllabusNotFound,
  SyllabusFailureKind.server => context.studentL10n.studentUiServerUnavailable,
  SyllabusFailureKind.rejected =>
    failure.serverMessage ?? context.studentL10n.studentUiRequestRejected,
  SyllabusFailureKind.network => context.studentL10n.studentUiNoInternet,
  SyllabusFailureKind.timeout => context.studentL10n.studentUiRequestTimeout,
  SyllabusFailureKind.cancelled =>
    context.studentL10n.studentUiRequestCancelled,
  SyllabusFailureKind.invalidResponse =>
    context.studentL10n.studentUiInvalidResponse,
  SyllabusFailureKind.unknown =>
    context.studentL10n.studentUiSyllabusLoadFailed,
};

class _FactGrid extends StatelessWidget {
  const _FactGrid({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 420 ? 3 : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items
                .map(
                  (item) => SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F6F4),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0x99111111),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: Color(0xFF111111),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _TextFieldBlock extends StatelessWidget {
  const _TextFieldBlock({required this.title, required this.text});
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final value = jsonText(text);
    if (value == null) return const SizedBox.shrink();
    final preview = value.replaceAll(RegExp(r'\s+'), ' ');
    return _GlassTile(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white.withValues(alpha: .50),
      borderRadius: BorderRadius.circular(14),
      borderColor: const Color(0x14111111),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        subtitle: Text(
          preview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: Color(0x99111111)),
        ),
        children: [
          SelectableText(
            value,
            style: const TextStyle(
              fontSize: 13,
              height: 1.52,
              color: Color(0xE6111111),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubCard extends StatelessWidget {
  const _SubCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.child,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .85)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: Color(0xA6111111),
                  ),
                ),
              ],
              if (child != null) ...[const SizedBox(height: 8), child!],
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _assessmentTile(BuildContext context, SyllabusAssessment assessment) {
  final weight = assessment.weight;
  final name = assessment.typeName ?? context.studentL10n.studentUiAssessment;
  return _SubCard(
    title: weight == null ? name : '$name · ${studentNumber(context, weight)}%',
    subtitle: assessment.description ?? '',
    icon: Icons.pie_chart_outline_rounded,
    child: weight == null
        ? null
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (weight / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0x151F6E77),
              color: AppColors.primary,
            ),
          ),
  );
}

/// Список или пустое состояние для раздела.
Widget _listOrEmpty<T>(List<T> items, Widget Function(T item) itemBuilder) {
  if (items.isEmpty) return const _EmptyText();
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final item in items) itemBuilder(item)],
  );
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Text(
      context.studentL10n.studentUiSectionEmpty,
      style: TextStyle(fontSize: 13, color: Color(0x99111111)),
    ),
  );
}

String? _weekLabel(BuildContext context, int? from, int? to) {
  if (from == null) return null;
  if (to != null && to != from) {
    return context.studentL10n.studentUiWeekRange(
      studentNumber(context, from),
      studentNumber(context, to),
    );
  }
  return context.studentL10n.studentUiWeekNumber(studentNumber(context, from));
}

String _hours(BuildContext context, double value) =>
    context.studentL10n.studentUiHourValue(studentNumber(context, value));

String? _languageLabel(BuildContext context, int? code) => switch (code) {
  0 => context.studentL10n.studentUiKazakh,
  1 => context.studentL10n.studentUiRussian,
  2 => context.studentL10n.studentUiEnglish,
  _ => null,
};

String? _deliveryLabel(BuildContext context, int? code) => switch (code) {
  0 => context.studentL10n.studentUiInPerson,
  1 => context.studentL10n.studentUiRemote,
  2 => context.studentL10n.studentUiBlended,
  _ => null,
};

String? _statusLabel(BuildContext context, int? code) => switch (code) {
  0 => context.studentL10n.studentUiDraft,
  1 => context.studentL10n.studentUiUnderReview,
  2 => context.studentL10n.studentUiApproved,
  3 => context.studentL10n.studentUiReturned,
  4 => context.studentL10n.studentUiArchived,
  _ => null,
};

String _literatureTypeLabel(BuildContext context, int? type) => switch (type) {
  0 => context.studentL10n.studentUiRequiredReading,
  1 => context.studentL10n.studentUiFurtherReading,
  2 => context.studentL10n.studentUiElectronicResource,
  _ => context.studentL10n.studentUiLiterature,
};
