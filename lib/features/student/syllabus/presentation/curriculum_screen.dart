import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_labels.dart';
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

import 'syllabus_labels.dart';

part 'widgets/curriculum_plan.dart';
part 'widgets/curriculum_discipline.dart';
part 'widgets/curriculum_motion.dart';

/// Учебный план года: дисциплины по семестрам с распределением часов.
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

  UniversalAppBar _appBar(BuildContext context) {
    final title = context.l10n.studentUiCurriculum;
    final style = Theme.of(context).textTheme.titleMedium!
        .copyWith(color: AppColors.text, fontWeight: FontWeight.w800);
    const titlePadding = EdgeInsets.symmetric(horizontal: 8);
    final horizontalInsets = MediaQuery.paddingOf(context).horizontal;
    // The leading slot and the bell (or its placeholder) occupy 56 dp each.
    final titleWidth =
        MediaQuery.sizeOf(context).width -
        horizontalInsets -
        112 -
        titlePadding.horizontal;
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.localeOf(context),
    )..layout(maxWidth: math.max(1.0, titleWidth));
    final height = math.max(kToolbarHeight, painter.height.ceilToDouble() + 12);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return UniversalAppBar(
      onBack: widget.onBack,
      toolbarHeight: height,
      title: Padding(
        padding: titlePadding,
        child: Text(
          title,
          style: style,
          textAlign: TextAlign.center,
          maxLines: lines,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(curriculumProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _appBar(context),
      body: plan.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (_, _) => AppStateView(
          compact: false,
          icon: Icons.error_outline,
          tone: AppStateTone.error,
          title: context.l10n.studentUiCurriculumLoadFailed,
          actionLabel: context.l10n.studentUiRetry,
          onAction: () => ref.invalidate(curriculumProvider),
        ),
        data: (list) {
          final pages = _pages(list);
          final semester = _visible(list);
          final index = pages.indexOf(semester);
          return _PlanBody(
            list: list,
            study: list.programmeCode != null || list.programmeName != null
                ? ref.watch(personCardProvider).value?.study
                : null,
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
