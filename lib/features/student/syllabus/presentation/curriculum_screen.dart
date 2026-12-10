import 'syllabus_labels.dart';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/widgets/study_hours_strip.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'widgets/curriculum_plan.dart';
part 'widgets/curriculum_discipline.dart';

/// Учебный план года: дисциплины по семестрам, часы сразу на карточке.
/// Открытие дисциплины открывает её утверждённый силлабус.
class CurriculumScreen extends ConsumerStatefulWidget {
  const CurriculumScreen({super.key, this.onBack});
  final VoidCallback? onBack;

  @override
  ConsumerState<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends ConsumerState<CurriculumScreen> {
  int? _semester;
  bool _chosen = false;

  List<int?> _pages(StudentSyllabusList list) => curriculumSemesters(list);

  int? _visible(StudentSyllabusList list) {
    final pages = _pages(list);
    if (pages.isEmpty) return null;
    if (_chosen && pages.contains(_semester)) return _semester;
    final current = list.currentSemester;
    if (current != null && pages.contains(current)) return current;
    return pages.first;
  }

  void _move(StudentSyllabusList list, int delta) {
    final pages = _pages(list);
    final index = pages.indexOf(_visible(list));
    final next = index + delta;
    if (index < 0 || next < 0 || next >= pages.length) return;
    setState(() {
      _semester = pages[next];
      _chosen = true;
    });
  }

  void _goCurrent(StudentSyllabusList list) {
    final current = list.currentSemester;
    if (current == null || !_pages(list).contains(current)) return;
    setState(() {
      _semester = current;
      _chosen = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(curriculumProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(context.l10n.studentUiCurriculum),
        onBack: widget.onBack,
      ),
      body: plan.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) {
          final l10n = context.l10n;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.account_tree_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.studentUiCurriculumLoadFailed),
                  TextButton(
                    onPressed: () => ref.invalidate(curriculumProvider),
                    child: Text(l10n.studentUiRetry),
                  ),
                ],
              ),
            ),
          );
        },
        data: (list) {
          final pages = _pages(list);
          final semester = _visible(list);
          final index = pages.indexOf(semester);
          return _PlanBody(
            list: list,
            semester: semester,
            canGoBack: index > 0,
            canGoForward: index >= 0 && index < pages.length - 1,
            onPrevious: () => _move(list, -1),
            onNext: () => _move(list, 1),
            onCurrent:
                list.currentSemester != null &&
                    semester != list.currentSemester &&
                    pages.contains(list.currentSemester)
                ? () => _goCurrent(list)
                : null,
          );
        },
      ),
    );
  }
}
