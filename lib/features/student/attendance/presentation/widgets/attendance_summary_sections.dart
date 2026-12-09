part of '../attendance_summary_screen.dart';

class _AttendanceSection extends StatelessWidget {
  const _AttendanceSection({
    required this.title,
    required this.icon,
    required this.children,
    this.childrenPadding = const EdgeInsets.fromLTRB(12, 0, 12, 12),
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final EdgeInsets childrenPadding;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    child: ExpansionTile(
      key: PageStorageKey('attendance-section-$title'),
      initiallyExpanded: false,
      tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      childrenPadding: childrenPadding,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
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
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .55,
          ),
          child: SingleChildScrollView(
            key: PageStorageKey('attendance-content-$title'),
            primary: false,
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.item, required this.name});
  final SubjectAttendanceSummary item;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        titleTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text),
        subtitleTextStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        onTap: () => _showAttendanceDetails(context, name, [
          '${l10n.attendanceMarkedCount}: ${item.marked}',
          '${l10n.attendancePresentCount}: ${item.present}',
          '${l10n.attendanceLateCount}: ${item.late}',
          '${l10n.attendanceAbsentCount}: ${item.absent}',
          '${l10n.attendanceExcusedCount}: ${item.excused}',
          '${l10n.attendanceMadeUpCount}: ${item.madeUp}',
        ]),
        title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${l10n.attendanceMarkedCount}: ${item.marked}  ·  '
          '${l10n.attendanceLateCount}: ${item.late}  ·  '
          '${l10n.attendanceAbsentCount}: ${item.absent}',
        ),
        trailing: Text(
          item.marked == 0 ? '—' : '${item.ratePct.round()}%',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
    );
  }
}

class _HistoryList extends StatefulWidget {
  const _HistoryList({super.key, required this.records, required this.names});
  final List<AttendanceHistoryRecord> records;
  final Map<String, String> names;
  @override
  State<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<_HistoryList> {
  AttendanceRecordStatus? status;
  bool madeUp = false;
  bool showFilters = false;
  DateTimeRange? period;
  final search = TextEditingController();

  Future<void> choosePeriod() async {
    final years = [
      DateTime.now().year,
      for (final record in widget.records) record.date.year,
      if (period != null) ...[period!.start.year, period!.end.year],
    ]..sort();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(years.first, 1, 1),
      lastDate: DateTime(years.last, 12, 31),
      initialDateRange: period,
    );
    if (mounted && selected != null) setState(() => period = selected);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = search.text.trim().toLowerCase();
    final visible = widget.records.where((record) {
      final name = widget.names[record.subjectIdEnc] ?? l10n.attendanceUnknownSubject;
      final day = DateUtils.dateOnly(record.date);
      final range = period;
      return (range == null || (!day.isBefore(range.start) && !day.isAfter(range.end))) &&
          (status == null || status == record.status) &&
          (!madeUp || record.isMadeUp) &&
          (name.toLowerCase().contains(query) ||
              (record.topicTitle ?? '').toLowerCase().contains(query));
    });
    return _AttendanceSection(
          title: l10n.attendanceHistory,
          icon: Icons.history_outlined,
          childrenPadding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: search,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: MaterialLocalizations.of(context).searchFieldLabel,
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        border: const OutlineInputBorder(),
                        suffixIcon: search.text.isEmpty ? null : IconButton(
                          tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(search.clear),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: MaterialLocalizations.of(context).dateRangePickerHelpText,
                    icon: const Icon(Icons.date_range_outlined),
                    onPressed: choosePeriod,
                  ),
                  IconButton.filledTonal(
                    tooltip: showFilters ? l10n.catalogHideFilters : l10n.catalogShowFilters,
                    isSelected: showFilters,
                    icon: Badge(
                      isLabelVisible: status != null || madeUp,
                      child: const Icon(Icons.tune),
                    ),
                    onPressed: () => setState(() => showFilters = !showFilters),
                  ),
                ],
              ),
            ),
            if (period case final range?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: InputChip(
                    label: Text('${MaterialLocalizations.of(context).formatCompactDate(range.start)} – ${MaterialLocalizations.of(context).formatCompactDate(range.end)}'),
                    onDeleted: () => setState(() => period = null),
                  ),
                ),
              ),
            if (showFilters)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  children: [
                    DropdownButtonFormField<AttendanceRecordStatus>(
                      initialValue: status,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.studentUiStatus),
                      items: [
                        DropdownMenuItem(value: null, child: Text(l10n.acAllTypes)),
                        for (final value in {...widget.records.map((r) => r.status), ?status})
                          DropdownMenuItem(value: value, child: Text(_statusName(context, value))),
                      ],
                      onChanged: (value) => setState(() => status = value),
                    ),
                    if (madeUp || widget.records.any((r) => r.isMadeUp))
                      DropdownButtonFormField<bool>(
                        initialValue: madeUp,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.attendanceMadeUp),
                        items: [
                          DropdownMenuItem(value: false, child: Text(l10n.acAllTypes)),
                          DropdownMenuItem(value: true, child: Text(l10n.attendanceMadeUp)),
                        ],
                        onChanged: (value) => setState(() => madeUp = value == true),
                      ),
                  ],
                ),
              ),
            if (visible.isEmpty)
              Text(l10n.attendanceNoHistory)
            else
              ...ListTile.divideTiles(color: AppColors.outline, tiles: visible.map(
                (item) => _HistoryCard(
                  item: item,
                  subjectName:
                      widget.names[item.subjectIdEnc] ?? l10n.attendanceUnknownSubject,
                ),
              )),
          ],
        );
  }
}

String _statusName(BuildContext context, AttendanceRecordStatus status) {
  final l10n = context.l10n;
  return switch (status) {
      AttendanceRecordStatus.absent => l10n.attendanceStatusAbsent,
      AttendanceRecordStatus.late => l10n.attendanceStatusLate,
      AttendanceRecordStatus.excused => l10n.attendanceStatusExcused,
      AttendanceRecordStatus.present => l10n.attendanceStatusPresent,
      AttendanceRecordStatus.unknown => l10n.attendanceStatusUnknown,
    };
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.subjectName});
  final AttendanceHistoryRecord item;
  final String subjectName;
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _statusName(context, item.status);
    return InkWell(
        onTap: () => _showAttendanceDetails(context, subjectName, [
          DateFormat.yMMMd(Localizations.localeOf(context).toString())
              .format(item.date),
          l10n.attendanceWeek(item.weekNo),
          status,
          if (item.isMadeUp) l10n.attendanceMadeUp,
          if (item.topicTitle != null) item.topicTitle!,
        ]),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subjectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.date)}'
                      ' · ${l10n.attendanceWeek(item.weekNo)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (item.topicTitle != null)
                      Text(
                        item.topicTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.isMadeUp)
                    Text(
                      l10n.attendanceMadeUp,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
    );
  }
}

class _ReferenceNotice extends StatelessWidget {
  const _ReferenceNotice();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(context.l10n.attendanceReferencesPartial),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = error is AttendanceSummaryFailure
        ? error as AttendanceSummaryFailure
        : null;
    final message = switch (failure?.kind) {
      AttendanceSummaryFailureKind.unauthorized =>
        l10n.attendanceSummaryUnauthorized,
      AttendanceSummaryFailureKind.forbidden => l10n.attendanceSummaryForbidden,
      AttendanceSummaryFailureKind.invalid => l10n.attendanceSummaryInvalid,
      _ => l10n.attendanceSummaryNetwork,
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              failure?.kind == AttendanceSummaryFailureKind.unauthorized ||
                      failure?.kind == AttendanceSummaryFailureKind.forbidden
                  ? Icons.lock_outline
                  : Icons.cloud_off_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

void _showAttendanceDetails(
  BuildContext context,
  String title,
  List<String> details,
) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: SelectableText(title),
      content: SelectableText(details.join('\n\n')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.studentUiClose),
        ),
      ],
    ),
  );
}
