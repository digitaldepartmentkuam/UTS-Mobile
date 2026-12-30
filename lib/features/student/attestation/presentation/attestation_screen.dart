// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/fold_groups.dart';
import '../../grade_journal/presentation/grade_journal_screen.dart';
import '../domain/attestation_models.dart';
import 'grades_labels.dart';
import 'widgets/grade_meters.dart';
import 'widgets/grades_term_view.dart';

enum _Group { blocked, open, closed }

_Group _groupOf(AttestationSubject subject) {
  if (subject.finalMark != null || subject.isClosed) return _Group.closed;
  if (subject.admitted == false && !subject.unavailable) return _Group.blocked;
  return _Group.open;
}

/// 0 — есть рейтинг или итог, 1 — хотя бы одна оценка, 2 — оценок нет.
int _markRank(AttestationSubject subject) {
  if (subject.finalMark != null) return 0;
  if (subject.unavailable) return subject.exam == null ? 2 : 1;
  if (subject.rating != null) return 0;
  return subject.first != null ||
          subject.second != null ||
          subject.exam != null
      ? 1
      : 2;
}

/// «Успеваемость»: дисциплины семестра с оценками за РК и экзамен.
/// Нажатие на дисциплину открывает её журнал.
class AttestationScreen extends StatelessWidget {
  const AttestationScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => GradesTermView(
    title: context.l10n.gradesTitle,
    onBack: onBack,
    builder: _subjects,
  );

  List<Widget> _subjects(
    BuildContext context,
    AttestationOverview overview,
    String? termKey,
  ) {
    final l = context.l10n;
    FoldGroup? group(_Group id, String title, IconData icon) {
      final subjects = [
        // Сначала дисциплины с оценками, внутри — порядок сервера.
        for (final rank in [0, 1, 2])
          for (final subject in overview.subjects)
            if (_groupOf(subject) == id && _markRank(subject) == rank) subject,
      ];
      if (subjects.isEmpty) return null;
      return FoldGroup(
        id: id.name,
        title: title,
        icon: icon,
        color: switch (id) {
          _Group.blocked => AppColors.error,
          _Group.open => AppColors.primary,
          _Group.closed => AppColors.success,
        },
        count: subjects.length,
        children: [
          for (final subject in subjects)
            _SubjectRow(
              subject: subject,
              minimum: overview.minimum,
              currentTerm: overview.term?.isCurrent ?? false,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GradeJournalScreen(
                    subject: subject,
                    termIdEnc: overview.termIdEnc,
                    termKey: termKey,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return [
      if (overview.minimum case final minimum?)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Text(
            l.gradesMinimum(localizedNumber(context, minimum)),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      FoldGroups(
        key: ValueKey('grades-groups-${overview.termIdEnc}'),
        groups: [
          ?group(
            _Group.blocked,
            l.gradesGroupBlocked,
            Icons.block_rounded,
          ),
          ?group(
            _Group.open,
            l.gradesGroupOpen,
            Icons.timelapse_rounded,
          ),
          ?group(
            _Group.closed,
            l.gradesGroupClosed,
            Icons.check_rounded,
          ),
        ],
      ),
    ];
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({
    required this.subject,
    required this.minimum,
    required this.currentTerm,
    required this.onTap,
  });

  final AttestationSubject subject;
  final int? minimum;
  final bool currentTerm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final status = _status(context);
    return InkWell(
      key: ValueKey('grades-subject-${subject.subjectIdEnc}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            GradeRing(subject: subject, minimum: minimum),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    gradesSubjectName(l, subject),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  if (!subject.unavailable || subject.exam != null) ...[
                    const SizedBox(height: 8),
                    GradeBars([
                      if (!subject.unavailable) ...[
                        (l.gradesRk1, subject.first),
                        (l.gradesRk2, subject.second),
                      ],
                      // Без допуска оценки за экзамен и не будет.
                      if (subject.exam != null || subject.admitted != false)
                        (l.gradesExam, subject.exam),
                    ]),
                  ],
                  if (status != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      status,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  /// Одна строка о том, что важно сейчас. Группа говорит, что допуска нет,
  /// строка — почему.
  /// Даты с часами телефона не сравниваются.
  String? _status(BuildContext context) {
    final l = context.l10n;
    if (subject.unavailable) return l.gradesUnavailable;
    if (subject.finalMark != null) return null;
    if (subject.isClosed) {
      // Итога нет, а группа «Завершены» причину не называет.
      return subject.admitted == false ? l.gradesNotAdmitted : null;
    }
    if (subject.admitted == false) {
      return gradesBlockReason(context, subject, minimum);
    }
    if (subject.exam != null) return null;
    final exam = gradesExamLine(context, subject);
    if (subject.admitted == true || exam != null) {
      return [
        if (subject.admitted == true) l.gradesAdmitted,
        ?exam,
      ].join(' · ');
    }
    if (!currentTerm) return null;
    final (label, ends) = subject.first == null
        ? (l.gradesRk1, subject.firstEnds)
        : (l.gradesRk2, subject.secondEnds);
    final day = gradesDay(context, ends);
    return day == null ? null : '$label ${l.gradesUntil(day)}';
  }
}
