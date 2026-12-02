part of '../syllabus_details_screen.dart';

const _syllabusTopicSurface = Color(0xFFF7F7F5);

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

String _activityName(BuildContext context, int activityType) {
  final l10n = context.l10n;
  return switch (activityType) {
    0 => l10n.studentUiLectures,
    1 => l10n.studentUiPracticalClasses,
    2 => l10n.studentUiLaboratoryClasses,
    3 => l10n.studentUiIndependentWork,
    4 => l10n.studentUiTeacherGuidedWork,
    _ => l10n.studentUiOtherClasses,
  };
}

class _TopicGroup extends StatelessWidget {
  const _TopicGroup({required this.title, required this.plans});
  final String title;
  final List<SyllabusTopicPlan> plans;

  @override
  Widget build(BuildContext context) => _GlassTile(
    margin: const EdgeInsets.only(bottom: 10),
    color: _syllabusTopicSurface,
    borderRadius: BorderRadius.circular(18),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.textMuted,
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        context.l10n.studentUiSectionCount(plans.length),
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
    final deadline = localizedDate(context, topic.deadline);
    final l10n = context.l10n;
    final facts = <(String, String)>[
      if (topic.methodName case final value?)
        (l10n.studentUiTeachingMethod, value),
      if (deadline != null) (l10n.studentUiDeadline, deadline),
      if (topic.deliverableForm case final value?)
        (l10n.studentUiSubmissionFormat, value),
      for (final allocation in plan.allocations) ...[
        if (allocation.hours case final value?)
          (l10n.studentUiHours, _hours(context, value)),
        if (allocation.maxPoints case final value?)
          (l10n.studentUiMaxPoints, localizedNumber(context, value)),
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
          topic.title ?? l10n.studentUiUntitledTopic,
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
            _MiniHeading(l10n.studentUiResource),
            _LinkRow(title: l10n.studentUiTopicMaterial, url: url),
          ],
          if (topic.literatureLinks.isNotEmpty) ...[
            _MiniHeading(l10n.studentUiLiterature),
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
              label: Text(l10n.studentUiOpenMaterial),
            ),
          ),
        ],
      ),
    );
  }
}
