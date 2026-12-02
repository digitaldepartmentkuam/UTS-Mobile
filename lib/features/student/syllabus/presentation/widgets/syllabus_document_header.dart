part of '../syllabus_details_screen.dart';

const _documentHeaderShadow = Color(0x241F6E77);
const _syllabusHeaderCaption = Color(0xCFF7FBFC);
const _headerSecondaryText = Color(0xE6F7FBFC);

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({
    required this.subject,
    required this.syllabus,
    required this.view,
  });

  final String subject;
  final SyllabusDetails syllabus;
  final SyllabusEnrollmentView view;

  @override
  Widget build(BuildContext context) {
    final authors = syllabus.instructors
        .map((person) => person.fullName)
        .whereType<String>()
        .join(', ');
    final semesters =
        view.planEntries
            .map((entry) => entry.semester)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort(_compareSemesters);
    final semesterLabel = semesters.isEmpty ? null : semesters.join(', ');
    final credits = syllabus.credits;
    final version = syllabus.version;
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: _documentHeaderShadow,
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.studentUiSyllabusHeading,
            style: TextStyle(
              color: _syllabusHeaderCaption,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subject,
            style: const TextStyle(
              color: AppColors.onPrimary,
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (credits != null)
                _HeaderPill(studentCredits(context, credits)),
              if (semesterLabel != null)
                _HeaderPill(l10n.studentUiSemesterHeader(semesterLabel)),
              if (version != null)
                _HeaderPill(l10n.studentUiVersionValue(version)),
            ],
          ),
          if (authors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              authors,
              style: const TextStyle(
                color: _headerSecondaryText,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

int _compareSemesters(String a, String b) =>
    (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0);

class _HeaderPill extends StatelessWidget {
  const _HeaderPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.onPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Стеклянная обёртка для ExpansionTile. Заливка и рамка рисуются через Material:
/// ListTile внутри ExpansionTile не должен находиться под DecoratedBox с цветом,
/// иначе Flutter выбрасывает assert про невидимый фон/ink.
