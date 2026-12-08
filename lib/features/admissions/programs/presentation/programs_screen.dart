import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

import '../application/program_providers.dart';
import '../domain/education_program.dart';
import '../domain/programs_page.dart';
import 'program_details_screen.dart';
import 'program_widgets.dart';
import 'admissions_error.dart';

class ProgramsScreen extends ConsumerStatefulWidget {
  const ProgramsScreen({super.key, this.academicYearId});
  final String? academicYearId;

  @override
  ConsumerState<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends ConsumerState<ProgramsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _level = 'all';
  String? _exam;
  int _page = 1;
  bool _filtersExpanded = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  FutureProvider<ProgramsPage> get _pageProvider {
    final year = widget.academicYearId;
    return year == null
        ? programsProvider(_page)
        : catalogForYearProvider((page: _page, year: year));
  }

  Future<void> _refresh() async {
    ref.invalidate(_pageProvider);
    try {
      await ref.read(_pageProvider.future);
    } catch (_) {
      // Ошибка отображается через AsyncValue.
    }
  }

  void _reset() => setState(() {
    _search.clear();
    _query = '';
    _level = 'all';
    _exam = null;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l.programsTitle),
        actions: [
          IconButton(
            tooltip: l.catalogRefresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: SafeArea(
        child: ref
            .watch(_pageProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_outlined,
                        size: 40,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 16),
                      const ApplicantServerErrorText(),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _refresh, child: Text(l.retry)),
                    ],
                  ),
                ),
              ),
              data: _content,
            ),
      ),
    );
  }

  InputDecoration _filterDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        labelStyle: const TextStyle(fontSize: 11),
        filled: true,
        fillColor: Colors.white.withValues(alpha: .6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );

  Widget _content(ProgramsPage data) {
    final l = AppLocalizations.of(context)!;
    final query = _query.toLowerCase();
    final exams = {
      for (final p in data.items)
        if (p.examType.trim().isNotEmpty && p.examType.toLowerCase() != 'none')
          p.examType.trim().toLowerCase(),
      ?_exam,
    }.toList()..sort();
    final items = data.items.where((p) {
      final level = switch (p.educationLevel.toLowerCase()) {
        'doctoral' || 'phd' => 'doctorate',
        final value => value,
      };
      return (_level == 'all' || level == _level) &&
          (_exam == null || p.examType.trim().toLowerCase() == _exam) &&
          (p.name.toLowerCase().contains(query) ||
              p.code.toLowerCase().contains(query));
    }).toList();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudentGlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const Key('program-search'),
                                  controller: _search,
                                  textInputAction: TextInputAction.search,
                                  onChanged: (value) =>
                                      setState(() => _query = value.trim()),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    hintText: l.catalogSearch,
                                    hintStyle: const TextStyle(
                                      fontSize: 13,
                                      color: programSecondary,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      color: AppColors.primary,
                                    ),
                                    suffixIcon: _query.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: l.catalogClear,
                                            icon: const Icon(
                                              Icons.close_rounded,
                                            ),
                                            onPressed: () => setState(() {
                                              _search.clear();
                                              _query = '';
                                            }),
                                          ),
                                    filled: true,
                                    fillColor: Colors.white.withValues(
                                      alpha: .6,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                expanded: _filtersExpanded,
                                child: SizedBox.square(
                                  dimension: 48,
                                  child: IconButton.filledTonal(
                                    key: const Key('program-filters-toggle'),
                                    tooltip: _filtersExpanded
                                        ? l.catalogHideFilters
                                        : l.catalogShowFilters,
                                    style: IconButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      backgroundColor: AppColors.primary
                                          .withValues(alpha: .08),
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _filtersExpanded = !_filtersExpanded,
                                    ),
                                    icon: const Icon(Icons.tune_rounded),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_filtersExpanded) ...[
                            const SizedBox(height: 10),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final stacked =
                                    constraints.maxWidth < 300 ||
                                    MediaQuery.textScalerOf(context).scale(12) >
                                        17;
                                final fieldWidth = stacked
                                    ? constraints.maxWidth
                                    : (constraints.maxWidth - 10) / 2;
                                return Wrap(
                                  spacing: 10,
                                  runSpacing: 12,
                                  children: [
                                    SizedBox(
                                      width: fieldWidth,
                                      child: DropdownButtonFormField<String>(
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: programText,
                                        ),
                                        key: ValueKey('level-$_level'),
                                        initialValue: _level,
                                        isExpanded: true,
                                        decoration: _filterDecoration(
                                          l.catalogLevel,
                                          Icons.school_outlined,
                                        ),
                                        items: [
                                          for (final value in [
                                            'all',
                                            'bachelor',
                                            'master',
                                            'doctorate',
                                          ])
                                            DropdownMenuItem(
                                              value: value,
                                              child: Text(
                                                value == 'all'
                                                    ? l.catalogAll
                                                    : programLevel(
                                                        context,
                                                        value,
                                                      ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (value) => setState(
                                          () => _level = value ?? 'all',
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: DropdownButtonFormField<String>(
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: programText,
                                        ),
                                        key: ValueKey('exam-$_exam'),
                                        initialValue: _exam,
                                        isExpanded: true,
                                        hint: Text(
                                          l.catalogAllTests,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        decoration: _filterDecoration(
                                          l.catalogExam,
                                          Icons.assignment_outlined,
                                        ),
                                        items: [
                                          DropdownMenuItem(
                                            value: null,
                                            child: Text(
                                              l.catalogAllTests,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          for (final code in exams)
                                            DropdownMenuItem(
                                              value: code,
                                              child: Text(
                                                programExam(context, code),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (value) =>
                                            setState(() => _exam = value),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l.catalogCount(
                      items.length.toString(),
                      data.totalCount.toString(),
                    ),
                    style: const TextStyle(
                      color: programSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (data.hasMore || _page > 1) ...[
                    const SizedBox(height: 6),
                    Text(
                      l.catalogPageHint,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: programSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    StudentGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 36,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(l.catalogEmpty, textAlign: TextAlign.center),
                            if (_query.isNotEmpty ||
                                _level != 'all' ||
                                _exam != null)
                              TextButton(
                                onPressed: _reset,
                                child: Text(l.catalogReset),
                              ),
                          ],
                        ),
                      ),
                    ),
                  for (final program in items) ...[
                    _ProgramCard(program: program),
                    const SizedBox(height: 12),
                  ],
                  if (data.hasMore || _page > 1) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        IconButton.filledTonal(
                          tooltip: l.catalogPrevious,
                          onPressed: _page > 1
                              ? () => setState(() => _page--)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text(l.catalogPage(data.pageNumber.toString())),
                        IconButton.filledTonal(
                          tooltip: l.catalogNext,
                          onPressed: data.hasMore
                              ? () => setState(() => _page++)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({required this.program});
  final EducationProgram program;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return StudentGlassCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () async {
          FocusScope.of(context).unfocus();
          final applied = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) =>
                  ProgramDetailsScreen(programId: program.id, program: program),
            ),
          );
          if (applied == true && context.mounted) Navigator.pop(context, true);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.school_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      program.code,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                program.name.isEmpty ? l.catalogAbout : program.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: programText,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ProgramBadge(programLevel(context, program.educationLevel)),
                  if (program.languageTrack?.isNotEmpty == true)
                    ProgramBadge(program.languageTrack!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
