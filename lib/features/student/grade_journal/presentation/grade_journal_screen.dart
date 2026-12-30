// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/fold_groups.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../../attestation/application/grades_providers.dart';
import '../../attestation/domain/attestation_models.dart';
import '../../attestation/presentation/grades_labels.dart';
import '../../attestation/presentation/widgets/grade_meters.dart';
import '../../attestation/presentation/widgets/grades_term_view.dart';
import '../domain/grade_journal_models.dart';

part 'widgets/journal_summary_card.dart';
part 'widgets/journal_section_card.dart';
part 'widgets/journal_class_sheet.dart';

enum _Filter {
  all,
  marks,
  missed,
  unmarked;

  bool matches(JournalClass item) => switch (this) {
    all => true,
    marks => item.value != null || item.isMadeUp,
    missed => item.isMissed,
    unmarked => item.isQuiet,
  };
}

/// «Журнал успеваемости» дисциплины: сводка оценок, ниже занятия по РК.
class GradeJournalScreen extends ConsumerStatefulWidget {
  const GradeJournalScreen({
    super.key,
    required this.subject,
    required this.termIdEnc,
    required this.termKey,
  });

  /// Дисциплина из списка: сводка видна сразу, до загрузки занятий.
  final AttestationSubject subject;
  final String? termIdEnc;

  /// Ключ [attestationProvider], из которого открыта дисциплина.
  final String? termKey;

  @override
  ConsumerState<GradeJournalScreen> createState() => _GradeJournalScreenState();
}

class _GradeJournalScreenState extends ConsumerState<GradeJournalScreen> {
  WorkKind? _kind;
  _Filter _filter = _Filter.all;
  final Set<int?> _expanded = {};

  GradeJournalKey get _key =>
      (subjectIdEnc: widget.subject.subjectIdEnc, termIdEnc: widget.termIdEnc);

  Future<void> _refresh() async {
    ref.invalidate(attestationProvider(widget.termKey));
    ref.invalidate(gradeJournalProvider(_key));
    try {
      await ref.read(gradeJournalProvider(_key).future);
    } catch (_) {
      // The provider state already shows the failure.
    }
  }

  void _backToSubjects() {
    // Дисциплины у студента уже нет: список нужно перечитать.
    ref.invalidate(attestationProvider(widget.termKey));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final journal = ref.watch(gradeJournalProvider(_key));
    final overview = ref.watch(attestationProvider(widget.termKey)).value;
    final subject =
        overview?.subjects
            .where((item) => item.subjectIdEnc == widget.subject.subjectIdEnc)
            .firstOrNull ??
        widget.subject;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(context.l10n.gradesJournalTitle)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            if (ref.watch(gradesDemoProvider)) const GradesDemoLabel(),
            _SummaryCard(subject: subject, minimum: overview?.minimum),
            ...journal.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: AppStateView.loading(),
                ),
              ],
              error: (error, _) => [
                GradesErrorView(
                  error: error,
                  compact: true,
                  onRetry: () => ref.invalidate(gradeJournalProvider(_key)),
                  onBackToSubjects: _backToSubjects,
                ),
              ],
              data: (journal) => _classes(journal, subject),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _classes(GradeJournal journal, AttestationSubject subject) {
    final l = context.l10n;
    final kinds = journal.kinds;
    final kind = kinds.contains(_kind) ? _kind : null;
    final past = [
      for (final item in journal.classes)
        if (!item.upcoming && (kind == null || item.kind == kind)) item,
    ];
    final sections = journalSections(past.where(_filter.matches).toList());
    int count(_Filter filter) => past.where(filter.matches).length;
    final showsAll = _filter == _Filter.all;
    return [
      if (journal.attendanceUnavailable || journal.makeupsUnavailable)
        _Notice([
          if (journal.attendanceUnavailable) l.gradesAttendanceUnavailable,
          if (journal.makeupsUnavailable) l.gradesMakeupsUnavailable,
        ]),
      if (journal.classes.any((item) => !item.upcoming))
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              if (kinds.length > 1)
                _KindMenu(
                  kinds: kinds,
                  selected: kind,
                  onSelected: (value) => setState(() => _kind = value),
                ),
              for (final filter in _Filter.values)
                // Пустой отбор выбирать незачем, но выбранный остаётся на месте.
                if (filter == _Filter.all ||
                    filter == _filter ||
                    count(filter) > 0)
                  _FilterChip(
                    key: ValueKey('grades-filter-${filter.name}'),
                    label: switch (filter) {
                      _Filter.all => l.gradesAllKinds,
                      _Filter.marks => l.gradesFilterMarks,
                      _Filter.missed => l.gradesFilterMissed,
                      _Filter.unmarked => l.gradesFilterUnmarked,
                    },
                    selected: filter == _filter,
                    onSelected: () => setState(() => _filter = filter),
                  ),
            ],
          ),
        ),
      if (sections.isEmpty)
        AppStateView(
          key: const Key('grades-journal-empty'),
          icon: Icons.inbox_outlined,
          title: showsAll && kind == null
              ? l.gradesNoClasses
              : l.gradesErrorNotFound,
        ),
      FoldGroups(
        expandAll: !showsAll,
        groups: [
          for (final section in sections)
            _sectionGroup(
              context,
              section: section,
              subject: subject,
              expanded: _expanded.contains(section.control),
              onToggle: !showsAll
                  ? null
                  : () => setState(() {
                      if (!_expanded.remove(section.control)) {
                        _expanded.add(section.control);
                      }
                    }),
            ),
        ],
      ),
    ];
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.lines);

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('grades-journal-notice'),
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: const BoxDecoration(
      color: AppColors.warningContainer,
      borderRadius: BorderRadius.all(Radius.circular(16)),
    ),
    child: Text(
      lines.join('\n'),
      style: const TextStyle(fontSize: 13, color: AppColors.warningText),
    ),
  );
}

/// Вид занятия: выпадающий список, чтобы отбор помещался в одну строку.
class _KindMenu extends StatelessWidget {
  const _KindMenu({
    required this.kinds,
    required this.selected,
    required this.onSelected,
  });

  final List<WorkKind> kinds;
  final WorkKind? selected;
  final ValueChanged<WorkKind?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final kind = selected;
    String label(WorkKind? value) =>
        value == null ? l.gradesAnyKind : gradesKindLabel(l, value);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: MenuAnchor(
        style: const MenuStyle(
          backgroundColor: WidgetStatePropertyAll(AppColors.surface),
          surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
            ),
          ),
        ),
        menuChildren: [
          for (final value in [null, ...kinds])
            MenuItemButton(
              key: ValueKey('grades-kind-${value?.name}'),
              onPressed: () => onSelected(value),
              trailingIcon: value == kind
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              child: Text(label(value)),
            ),
        ],
        builder: (_, controller, _) => ActionChip(
          key: const Key('grades-kind-menu'),
          avatar: Icon(
            Icons.tune_rounded,
            size: 18,
            color: kind == null ? AppColors.primary : AppColors.onPrimary,
          ),
          label: Text(kind == null ? l.gradesKindFilter : label(kind)),
          backgroundColor: kind == null
              ? AppColors.glassSurface
              : AppColors.primary,
          labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kind == null ? AppColors.text : AppColors.onPrimary,
          ),
          side: BorderSide(
            color: kind == null ? AppColors.glassBorder : AppColors.primary,
          ),
          shape: const StadiumBorder(),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppColors.glassSurface,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.onPrimary : AppColors.text,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.glassBorder,
      ),
      shape: const StadiumBorder(),
      onSelected: (_) => onSelected(),
    ),
  );
}
