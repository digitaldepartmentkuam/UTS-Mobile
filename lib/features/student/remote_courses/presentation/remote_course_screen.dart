import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../application/remote_courses_providers.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';
import 'remote_course_formatters.dart';
import 'remote_work_screen.dart';
import 'widgets/remote_course_card.dart';
import 'widgets/remote_course_layout.dart';

class RemoteCourseScreen extends ConsumerStatefulWidget {
  const RemoteCourseScreen({super.key, required this.initialCourse});
  final RemoteCourse initialCourse;
  @override
  ConsumerState<RemoteCourseScreen> createState() => _RemoteCourseScreenState();
}

class _RemoteCourseScreenState extends ConsumerState<RemoteCourseScreen> {
  int? _initialWeek;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final data = ref.watch(remoteCoursesProvider);
    final initial = widget.initialCourse;
    if (initial.id == null) {
      ref.listen(remoteCoursesProvider, (previous, next) {
        if (previous?.isLoading != true || next.isLoading || next.hasError) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final route = ModalRoute.of(context);
          if (route != null && route.isActive && !route.isFirst) {
            route.navigator?.removeRoute(route);
          }
        });
      });
    }
    final course = initial.id == null || data.value == null
        ? initial
        : data.value!.where((course) => course.id == initial.id).firstOrNull;
    final names = ref.watch(remoteSubjectNamesProvider).value?.names;
    Future<void> refresh() async {
      try {
        ref.invalidate(remoteCoursesProvider);
        await ref.read(remoteCoursesProvider.future);
      } on RemoteFailure {
        // The provider supplies the visible error alongside any previous data.
      }
    }

    if (course == null) {
      return RemoteCoursePage(
        title: l.remoteCourse,
        child: RemoteLoadError(
          const RemoteFailure(RemoteFailureKind.notFound),
          refresh,
        ),
      );
    }
    final weeks = course.weeks;
    _initialWeek ??=
        weeks.entries
            .where(
              (entry) => entry.value.any(
                (work) =>
                    work.canOpen && work.status != AssignmentStatus.accepted,
              ),
            )
            .firstOrNull
            ?.key ??
        weeks.keys.firstOrNull;
    final subject = names?[course.subjectId] ?? l.remoteUnknownSubject;

    return RemoteCoursePage(
      title: l.remoteCourse,
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: remotePagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            RemoteCourseCard(course: course, subject: subject, fullTitle: true),
            if (course.mode == RemoteMode.window &&
                (course.windowStart != null || course.windowEnd != null))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l.remoteWindow(
                    remoteDate(context, course.windowStart ?? '—'),
                    remoteDate(context, course.windowEnd ?? '—'),
                  ),
                ),
              ),
            if (data.hasError) RemoteLoadError(data.error, refresh),
            for (final week in weeks.entries)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: RemoteSection(
                  key: ValueKey(week.key),
                  title: l.remoteWeek(localizedNumber(context, week.key)),
                  icon: Icons.calendar_today_outlined,
                  expanded: week.key == _initialWeek,
                  children: [
                    for (final work in week.value) _WorkRow(work, subject),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkRow extends StatelessWidget {
  const _WorkRow(this.work, this.subject);
  final RemoteWorkSummary work;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final color = remoteStatusColor(
      context,
      work.status,
      overdue: work.overdue,
      opened: work.opened,
    );
    final statusStyle = theme.textTheme.bodySmall?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
    );
    final detailsStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListTile(
      enabled: work.canOpen,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        work.opened ? remoteStatusIcon(work.status) : Icons.lock_outline,
        color: color,
      ),
      title: Text(
        work.title.isEmpty ? l.remoteWork : work.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              work.opened ? remoteStatus(context, work.status) : l.remoteClosed,
              style: statusStyle,
            ),
            if (!work.opened && work.opensAt != null)
              Text(
                l.remoteOpens(remoteDate(context, work.opensAt!)),
                style: detailsStyle,
              ),
            if (work.due != null)
              Text(
                l.remoteDue(remoteDate(context, work.due!)),
                style: detailsStyle,
              ),
            if (work.points != null)
              Text(
                l.remotePoints(localizedNumber(context, work.points!)),
                style: detailsStyle?.copyWith(fontWeight: FontWeight.w700),
              ),
            if (work.overdue)
              Text(
                l.remoteOverdue,
                style: statusStyle?.copyWith(
                  color: remoteStatusColor(context, work.status, overdue: true),
                ),
              ),
          ],
        ),
      ),
      trailing: work.canOpen
          ? Icon(Icons.chevron_right, color: remoteAccent(context), size: 20)
          : null,
      onTap: !work.canOpen
          ? null
          : () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    RemoteWorkScreen(id: work.id!, subject: subject),
              ),
            ),
    );
  }
}
