part of '../syllabus_details_screen.dart';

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
    color: Colors.transparent,
    borderRadius: BorderRadius.zero,
    child: AppExpansionTile(
      visualDensity: VisualDensity.compact,
      shape: _noTileBorder,
      collapsedShape: _noTileBorder,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: EdgeInsets.zero,
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.textMuted,
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
    final l10n = context.l10n;
    final title = topic.title?.trim();
    final description = _readable(topic.description);
    final titleText = _readable(topic.title);
    return _GlassTile(
      color: Colors.transparent,
      borderRadius: BorderRadius.zero,
      child: AppExpansionTile(
        shape: _noTileBorder,
        collapsedShape: _noTileBorder,
        tilePadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
        title: Text(
          title == null || title.isEmpty ? l10n.studentUiUntitledTopic : title,
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        subtitle: week == null
            ? null
            : Text(
                week,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: AppColors.primary,
                ),
              ),
        children: [
          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (description != null && description != titleText)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                for (final line in _topicLines(context, topic, plan))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      line,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                if (topic.resourceUrl case final url?)
                  _LinkRow(title: l10n.studentUiTopicMaterial, url: url),
                for (final link in topic.literatureLinks)
                  if (link.label.isNotEmpty)
                    _LinkRow(title: link.label, url: link.url),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 32),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SyllabusMaterialScreen(
                          topic: topic,
                          activityType: topic.activityType ?? -1,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: Text(
                      l10n.studentUiOpenMaterial,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _readable(String? raw) {
  final text = raw
      ?.replaceAll(RegExp(r'https?://\S+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

List<String> _topicLines(
  BuildContext context,
  SyllabusTopic topic,
  SyllabusTopicPlan plan,
) {
  final l10n = context.l10n;
  final deadline = localizedDate(context, topic.deadline);
  final lines = <String>[
    if (_readable(topic.methodName) case final value?)
      '${l10n.studentUiTeachingMethod} · $value',
    if (deadline != null) '${l10n.studentUiDeadline} · $deadline',
    if (_readable(topic.deliverableForm) case final value?)
      '${l10n.studentUiSubmissionFormat} · $value',
  ];
  final seen = <String>{};
  for (final allocation in plan.allocations) {
    final value = _allocationValue(context, allocation);
    if (value == null || !seen.add(value)) continue;
    final name = allocation.enrollmentTypeName?.trim();
    lines.add(name != null && name.isNotEmpty ? '$name · $value' : value);
  }
  return lines;
}

String? _allocationValue(BuildContext context, SyllabusAllocation allocation) {
  final parts = <String>[
    if (allocation.hours case final value?) _hours(context, value),
    if (allocation.maxPoints case final value?)
      '${context.l10n.studentUiMaxPoints} ${localizedNumber(context, value)}',
  ];
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}
