import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../application/schedule_controller.dart';
import '../application/schedule_references_controller.dart';
import '../domain/schedule_models.dart';
import '../domain/schedule_references.dart';
import '../domain/schedule_repository.dart';
import 'attendance_panel.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  int _selectedDayIndex = DateTime.now().weekday.clamp(1, 6) - 1;

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(scheduleProvider);
    final references = ref.watch(scheduleReferencesProvider);
    return schedule.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorView(
        statusCode: error is ScheduleFailure ? error.statusCode : null,
        onRetry: () => ref.invalidate(scheduleProvider),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () => ref.refresh(scheduleProvider.future),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(data: data)),
            if (data.isChangingWeek)
              const SliverToBoxAdapter(child: LinearProgressIndicator()),
            if (data.changeError case final message?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            if (references.value?.failed.isNotEmpty == true)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Часть названий временно недоступна'),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(scheduleReferencesProvider.notifier)
                            .reload(),
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: _Days(
                dates: data.dates,
                selected: _selectedDayIndex,
                onChanged: (day) => setState(() => _selectedDayIndex = day),
              ),
            ),
            _lessons(data, references),
            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  Widget _lessons(
    ScheduleState data,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (data.dates.length < 6 || _selectedDayIndex >= data.dates.length) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text('Сервер вернул неполные даты учебной недели'),
        ),
      );
    }
    final selectedDate = data.dates[_selectedDayIndex];
    final lessons =
        data.sessions
            .where((session) => _sameDay(session.date, selectedDate))
            .toList()
          ..sort((a, b) => a.slot.startTime.compareTo(b.slot.startTime));
    if (lessons.isEmpty) {
      if (data.invalidDateCount > 0 || data.undeterminedCount > 0) {
        return const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Часть расписания содержит некорректные данные о датах или группах. Пустой день подтвердить невозможно.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('В этот день занятий нет')),
      );
    }
    return SliverList.builder(
      itemCount: lessons.length,
      itemBuilder: (context, index) => _LessonCard(
        session: lessons[index],
        references: references,
        onTap: () => _showDetails(lessons[index]),
      ),
    );
  }

  bool _sameDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  void _showDetails(TimetableSession session) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _LessonDetails(session: session),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.data});
  final ScheduleState data;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.student.groupName.isEmpty
              ? 'Группа не указана'
              : data.student.groupName,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: data.term.idEnc,
          decoration: const InputDecoration(
            labelText: 'Семестр',
            border: OutlineInputBorder(),
          ),
          items: data.terms
              .map(
                (term) =>
                    DropdownMenuItem(value: term.idEnc, child: Text(term.name)),
              )
              .toList(),
          onChanged: (id) {
            final term = data.terms
                .where((item) => item.idEnc == id)
                .firstOrNull;
            if (term != null) {
              ref.read(scheduleProvider.notifier).selectAcademicTerm(term);
            }
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Предыдущая неделя',
              onPressed: () =>
                  ref.read(scheduleProvider.notifier).changeWeek(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '${data.week}-я учебная неделя',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            IconButton(
              tooltip: 'Следующая неделя',
              onPressed: () =>
                  ref.read(scheduleProvider.notifier).changeWeek(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Days extends StatelessWidget {
  const _Days({
    required this.dates,
    required this.selected,
    required this.onChanged,
  });
  final List<DateTime> dates;
  final int selected;
  final ValueChanged<int> onChanged;
  static const names = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 58,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) => ChoiceChip(
        label: Text(
          '${names[index]} ${index < dates.length ? dates[index].day : '—'}',
        ),
        selected: selected == index,
        onSelected: (_) => onChanged(index),
      ),
    ),
  );
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.session,
    required this.references,
    required this.onTap,
  });
  final TimetableSession session;
  final AsyncValue<ScheduleReferences> references;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 62,
              child: Text(
                '${session.slot.startTime}\n${session.slot.endTime}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ReferenceText.subject(session, references),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${session.lessonType.label} • ${_ReferenceText.room(session, references)}',
                  ),
                  Text(
                    _ReferenceText.teacher(session.primaryTeacher, references),
                  ),
                  if (session.state == TimetableSessionState.cancelled)
                    const Chip(label: Text('Отменено')),
                  if (session.state == TimetableSessionState.moved)
                    const Chip(label: Text('Перенесено')),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LessonDetails extends ConsumerWidget {
  const _LessonDetails({required this.session});
  final TimetableSession session;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final references = ref.watch(scheduleReferencesProvider);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Дисциплина', style: Theme.of(context).textTheme.titleLarge),
              Text(
                _ReferenceText.subject(session, references),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text('Тип: ${session.lessonType.label}'),
              if (session.topic?.trim().isNotEmpty == true)
                Text('Тема: ${session.topic}'),
              const SizedBox(height: 16),
              Text(
                'Дата и время',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(DateFormat('dd.MM.yyyy').format(session.date)),
              Text('${session.slot.startTime}–${session.slot.endTime}'),
              Text(
                session.slot.number == null
                    ? 'Номер пары не указан'
                    : 'Пара №${session.slot.number}',
              ),
              const SizedBox(height: 16),
              Text(
                'Преподаватель',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(_ReferenceText.teacher(session.primaryTeacher, references)),
              for (final teacher in session.teachers.where(
                (item) => item != session.primaryTeacher,
              ))
                Text(
                  'Дополнительный: ${_ReferenceText.teacher(teacher, references)}',
                ),
              const SizedBox(height: 16),
              Text('Аудитория', style: Theme.of(context).textTheme.titleMedium),
              Text(_ReferenceText.room(session, references)),
              const SizedBox(height: 16),
              Text('Группа', style: Theme.of(context).textTheme.titleMedium),
              if (session.groups.isEmpty) const Text('Группы не указаны'),
              for (final group in session.groups) ...[
                Text(_ReferenceText.group(group, references)),
                if (group.isAllActive) const Text('Все активные подгруппы'),
                if (!group.isAllActive &&
                    group.subgroupIdEnc?.isNotEmpty == true)
                  const Text('Подгруппа'),
              ],
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context)!.attendanceTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              AttendancePanel(sessionId: session.idEnc),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceText {
  static String subject(
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.subjectName?.trim().isNotEmpty == true) {
      return session.subjectName!;
    }
    return _resolve(
      references,
      ScheduleReferenceKind.subjects,
      session.subjectIdEnc,
      loading: 'Название дисциплины загружается…',
      unavailable: 'Справочник дисциплин недоступен',
      missing: 'Название дисциплины не найдено',
      map: (refs) => refs.subjects,
    );
  }

  static String room(
    TimetableSession session,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (session.roomName?.trim().isNotEmpty == true) return session.roomName!;
    if (session.roomIdEnc?.isNotEmpty != true) return 'Аудитория не назначена';
    return _resolve(
      references,
      ScheduleReferenceKind.rooms,
      session.roomIdEnc!,
      loading: 'Аудитория загружается…',
      unavailable: 'Справочник аудиторий недоступен',
      missing: 'Номер аудитории не найден',
      map: (refs) => refs.rooms,
    );
  }

  static String teacher(
    SessionTeacher? teacher,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (teacher == null) return 'Преподаватель не назначен';
    if (teacher.name?.trim().isNotEmpty == true) return teacher.name!;
    return _resolve(
      references,
      ScheduleReferenceKind.teachers,
      teacher.idEnc,
      loading: 'Преподаватель загружается…',
      unavailable: 'Справочник преподавателей недоступен',
      missing: 'Имя преподавателя не найдено',
      map: (refs) => refs.teachers,
    );
  }

  static String group(
    SessionGroup group,
    AsyncValue<ScheduleReferences> references,
  ) {
    if (group.name?.trim().isNotEmpty == true) return group.name!;
    return _resolve(
      references,
      ScheduleReferenceKind.groups,
      group.idEnc,
      loading: 'Название группы загружается…',
      unavailable: 'Справочник групп недоступен',
      missing: 'Название группы не найдено',
      map: (refs) => refs.groups,
    );
  }

  static String _resolve(
    AsyncValue<ScheduleReferences> references,
    ScheduleReferenceKind kind,
    String id, {
    required String loading,
    required String unavailable,
    required String missing,
    required Map<String, String> Function(ScheduleReferences) map,
  }) => references.when(
    loading: () => loading,
    error: (_, _) => unavailable,
    data: (refs) {
      if (refs.failedToLoad(kind)) return unavailable;
      return map(refs)[id] ?? missing;
    },
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.statusCode, required this.onRetry});
  final int? statusCode;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            statusCode == 403 ? Icons.lock_outline : Icons.cloud_off_outlined,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            statusCode == 403
                ? 'Нет доступа к расписанию (403)'
                : statusCode == 400
                ? 'Сервер отклонил параметры расписания (400)'
                : 'Не удалось загрузить расписание. Проверьте подключение.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Повторить')),
        ],
      ),
    ),
  );
}
