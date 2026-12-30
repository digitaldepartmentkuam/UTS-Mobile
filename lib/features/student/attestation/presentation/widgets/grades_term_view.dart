// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../../../../shared/widgets/app_state_view.dart';
import '../../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../../../../shared/widgets/universal_app_bar.dart';
import '../../application/grades_providers.dart';
import '../../domain/attestation_models.dart';
import '../grades_labels.dart';

/// Экран дисциплин одного семестра с переключателем семестров.
///
/// Переключатель остаётся на месте, пока загружается другой семестр или
/// загрузка не удалась: иначе из ошибки некуда было бы вернуться.
class GradesTermView extends ConsumerStatefulWidget {
  const GradesTermView({
    super.key,
    required this.title,
    required this.builder,
    this.onBack,
  });

  final String title;
  final VoidCallback? onBack;

  /// Содержимое семестра. `termKey` — ключ [attestationProvider] этого ответа.
  final List<Widget> Function(
    BuildContext context,
    AttestationOverview overview,
    String? termKey,
  )
  builder;

  @override
  ConsumerState<GradesTermView> createState() => _GradesTermViewState();
}

class _GradesTermViewState extends ConsumerState<GradesTermView> {
  /// `null` — текущий семестр, его выбирает сервер.
  String? _termKey;
  String? _defaultId;
  List<GradesTerm> _terms = const [];

  void _select(GradesTerm term) =>
      setState(() => _termKey = term.idEnc == _defaultId ? null : term.idEnc);

  Future<void> _refresh() async {
    ref.invalidate(attestationProvider(_termKey));
    try {
      await ref.read(attestationProvider(_termKey).future);
    } catch (_) {
      // The provider state already shows the failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    final grades = ref.watch(attestationProvider(_termKey));
    final overview = grades.hasError ? null : grades.value;
    if (overview != null) {
      _terms = [...overview.terms]
        ..sort((a, b) => (a.dateStart ?? '').compareTo(b.dateStart ?? ''));
      if (_termKey == null) _defaultId = overview.termIdEnc;
    }
    final index = _terms.indexWhere(
      (term) => term.idEnc == (_termKey ?? _defaultId),
    );
    final loading = grades.isLoading && overview == null;

    Widget error({required bool compact}) => GradesErrorView(
      error: grades.error!,
      compact: compact,
      onRetry: () => ref.invalidate(attestationProvider(_termKey)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(widget.title), onBack: widget.onBack),
      body: index < 0 && overview == null
          ? loading
                ? const AppStateView.loading(compact: false)
                : error(compact: false)
          : RefreshIndicator(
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
                  if (index >= 0)
                    _TermSwitcher(
                      terms: _terms,
                      index: index,
                      onSelect: _select,
                    ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 32),
                      child: AppStateView.loading(),
                    )
                  else if (overview == null)
                    error(compact: true)
                  else if (overview.subjects.isEmpty)
                    AppStateView(
                      key: const Key('grades-empty'),
                      icon: Icons.inbox_outlined,
                      title: context.l10n.gradesNoSubjects,
                    )
                  else
                    ...widget.builder(context, overview, _termKey),
                ],
              ),
            ),
    );
  }
}

class _TermSwitcher extends StatelessWidget {
  const _TermSwitcher({
    required this.terms,
    required this.index,
    required this.onSelect,
  });

  final List<GradesTerm> terms;
  final int index;
  final ValueChanged<GradesTerm> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final term = terms[index];
    final number = term.semesterNo;
    final period = gradesTermPeriod(context, term);
    final current = terms.where((item) => item.isCurrent).firstOrNull;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          children: [
            Row(
              children: [
                _TermButton(
                  key: const Key('grades-previous-term'),
                  icon: Icons.chevron_left,
                  tooltip: l.catalogPrevious,
                  onPressed: index > 0
                      ? () => onSelect(terms[index - 1])
                      : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        number == null
                            ? l.studentUiSemesterUnspecified
                            : l.studentUiSemesterNumber(
                                localizedNumber(context, number),
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      if (period != null)
                        Text(
                          period,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                _TermButton(
                  key: const Key('grades-next-term'),
                  icon: Icons.chevron_right,
                  tooltip: l.catalogNext,
                  onPressed: index < terms.length - 1
                      ? () => onSelect(terms[index + 1])
                      : null,
                ),
              ],
            ),
            if (current != null && !term.isCurrent)
              TextButton(
                key: const Key('grades-current-term'),
                onPressed: () => onSelect(current),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(l.studentUiCurrentSemester),
              ),
          ],
        ),
      ),
    );
  }
}

class _TermButton extends StatelessWidget {
  const _TermButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(40),
      iconSize: 22,
      backgroundColor: AppColors.primary.withValues(alpha: .11),
      foregroundColor: AppColors.primary,
      disabledBackgroundColor: AppColors.disabledSurface,
      disabledForegroundColor: AppColors.textDisabled,
    ),
  );
}

/// Пометка debug-сборки с выдуманными оценками.
class GradesDemoLabel extends StatelessWidget {
  const GradesDemoLabel({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      context.l10n.gradesDemo,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 12, color: AppColors.warningText),
    ),
  );
}
