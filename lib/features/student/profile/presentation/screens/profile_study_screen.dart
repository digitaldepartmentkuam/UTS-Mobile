part of '../profile_detail_screens.dart';

class ProfileStudyScreen extends StatelessWidget {
  const ProfileStudyScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: context.l10n.studentUiStudy,
    builder: (context, ref, card) {
      final s = card.study;
      final names = _Names.of(context, ref);
      final l10n = context.l10n;
      final payment = s.hasGrant
          ? (s.grantType == null
                ? l10n.studentUiGrant
                : l10n.studentUiGrantType(s.grantType!))
          : l10n.studentUiPaid;
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withDividers([
                _DetailRow(label: l10n.studentUiProgram, value: s.programme),
                _DetailRow(
                  label: l10n.studentUiProgramCode,
                  value: s.officialCode,
                  emptyLabel: l10n.studentUiNotFilled,
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: l10n.studentUiProgramGroup,
                  value: _joinParts([
                    s.programmeGroupCode,
                    s.programmeGroupName,
                  ], sep: ' · '),
                  emptyLabel: l10n.studentUiNotFilled,
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: l10n.studentUiDegree,
                  value: names.text('degree', s.academicDegree),
                  emptyLabel: l10n.studentUiNotAssigned,
                  highlightEmpty: true,
                ),
                _DetailRow(label: l10n.studentUiGroup, value: s.groupName),
                _DetailRow(
                  label: l10n.studentUiCourseYear,
                  value: s.courseYear?.toString(),
                  emptyLabel: l10n.studentUiNotFilled,
                  highlightEmpty: true,
                ),
                _DetailRow(
                  label: l10n.studentUiLanguageOfInstruction,
                  value: labelOf(languageLabels(l10n), s.language),
                  emptyLabel: l10n.studentUiNotFilled,
                  highlightEmpty: true,
                ),
                _DetailRow(label: l10n.studentUiStudyMode, value: s.studyForm),
                _DetailRow(label: l10n.studentUiFunding, value: payment),
                _DetailRow(
                  label: l10n.studentUiAdmissionDate,
                  value: _formatDate(context, s.admissionDate),
                ),
                _DetailRow(
                  label: l10n.studentUiAdmissionYear,
                  value: s.enrollmentYear,
                ),
                _DetailRow(
                  label: l10n.studentUiDormitory,
                  value: labelOf(dormitoryLabels(l10n), s.dormitoryNeed),
                  emptyLabel: l10n.studentUiNotSpecified,
                  highlightEmpty: true,
                ),
              ]),
            ),
          ),
        ),
        if (card.can.setDormitory) ...[
          const SizedBox(height: 16),
          _EditButton(
            label: l10n.studentUiEditDormitory,
            icon: Icons.apartment_outlined,
            onPressed: () =>
                _showDormitoryDialog(context, ref, s.dormitoryNeed),
          ),
        ],
      ];
    },
  );
}

// ───────────────────────────── общие части экранов ─────────────────────────────

/// Экран анкеты: загрузка, ошибка с повтором и содержимое из [builder].
