import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../application/remote_courses_providers.dart';
import '../domain/remote_course_failure.dart';
import 'remote_course_screen.dart';
import 'remote_course_formatters.dart';
import 'widgets/remote_course_card.dart';
import 'widgets/remote_course_layout.dart';

class RemoteCoursesScreen extends ConsumerWidget {
  const RemoteCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final courseState = ref.watch(remoteCoursesProvider);
    final namesState = ref.watch(remoteSubjectNamesProvider);
    final courses = courseState.value;
    final names = namesState.value?.names ?? const <String, String>{};
    final namesError = namesState.error ?? namesState.value?.failure;
    Future<void> refresh() async {
      try {
        ref.invalidate(remoteCoursesProvider);
        await ref.read(remoteCoursesProvider.future);
        if (context.mounted) await ref.read(remoteSubjectNamesProvider.future);
      } on RemoteFailure {
        // The relevant provider retains the error for rendering.
      }
    }

    final child = courses == null
        ? (courseState.isLoading
              ? const AppStateView.loading()
              : RemoteLoadError(courseState.error, refresh))
        : RefreshIndicator(
            onRefresh: refresh,
            child: ListView.builder(
              padding: remotePagePadding(context),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: courses.isEmpty ? 1 : courses.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  if (courseState.hasError) {
                    return RemoteLoadError(courseState.error, refresh);
                  }
                  if (courses.isEmpty) {
                    return AppStateView(
                      icon: Icons.school_outlined,
                      title: l.remoteEmpty,
                      scrollable: false,
                    );
                  }
                  final missingNames = courses.any(
                    (course) =>
                        course.subjectId != null &&
                        !names.containsKey(course.subjectId),
                  );
                  if (namesError != null ||
                      (missingNames && !namesState.isLoading)) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RemoteGlassCard(
                        child: ListTile(
                          title: Text(l.remoteMissingSubjects),
                          subtitle: namesError != null
                              ? Text(remoteFailureText(context, namesError))
                              : null,
                          trailing: IconButton(
                            tooltip: l.retry,
                            icon: const Icon(Icons.refresh),
                            onPressed: () =>
                                ref.invalidate(remoteSubjectNamesProvider),
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }
                final course = courses[index - 1];
                final subject =
                    names[course.subjectId] ?? l.remoteUnknownSubject;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == courses.length ? 0 : 12,
                  ),
                  child: RemoteCourseCard(
                    course: course,
                    subject: subject,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            RemoteCourseScreen(initialCourse: course),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
    return RemoteCoursePage(title: l.remoteCourses, child: child);
  }
}
