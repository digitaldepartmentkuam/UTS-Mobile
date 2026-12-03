import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class _SummaryRepository implements AttendanceSummaryRepository {
  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async =>
      MyAttendanceSummary(
        termIdEnc: termIdEnc,
        subjects: const [
          SubjectAttendanceSummary(
            subjectIdEnc: 'subject',
            marked: 10,
            present: 6,
            late: 2,
            excused: 1,
            absent: 1,
            madeUp: 0,
            ratePct: 70,
            rateWithExcusedPct: 80,
          ),
        ],
        absences: [
          AttendanceHistoryRecord(
            date: DateTime(2026, 11, 27),
            weekNo: 12,
            subjectIdEnc: 'subject',
            status: AttendanceRecordStatus.late,
            isMadeUp: false,
            topicTitle: 'Тема занятия',
          ),
        ],
      );
}

class _ReferencesController extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async =>
      const ScheduleReferences(subjects: {'subject': 'Дисциплина'});
}

const _longSubject =
    'Очень длинное полное название учебной дисциплины '
    'с дополнительными сведениями, которые не помещаются в две строки карточки';

class _LongReferencesController extends ScheduleReferencesController {
  @override
  Future<ScheduleReferences> build() async =>
      const ScheduleReferences(subjects: {'subject': _longSubject});
}

void main() {
  testWidgets('subject and history cards open complete scrollable details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceSummaryRepositoryProvider.overrideWithValue(
            _SummaryRepository(),
          ),
          scheduleReferencesProvider.overrideWith(
            _LongReferencesController.new,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendanceSummaryScreen(termIdEnc: 'term')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('По дисциплинам'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_longSubject));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, _longSubject), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('По дисциплинам'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_longSubject));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, _longSubject), findsOneWidget);
    expect(find.textContaining('Тема занятия'), findsWidgets);
    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('category selection shows its share of all marked lessons', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceSummaryRepositoryProvider.overrideWithValue(
            _SummaryRepository(),
          ),
          scheduleReferencesProvider.overrideWith(_ReferencesController.new),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendanceSummaryScreen(termIdEnc: 'term')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('60%'), findsOneWidget);
    await tester.tap(find.text('Опоздал'));
    await tester.pumpAndSettle();
    expect(find.text('20%'), findsOneWidget);
    await tester.tap(find.text('Отсутствовал'));
    await tester.pumpAndSettle();
    expect(find.text('10%'), findsOneWidget);
    await tester.tapAt(
      tester.getCenter(find.byKey(const Key('attendance-ring'))) +
          const Offset(-66, 24),
    );
    await tester.pumpAndSettle();
    expect(find.text('20%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history expands and shows attendance record', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceSummaryRepositoryProvider.overrideWithValue(
            _SummaryRepository(),
          ),
          scheduleReferencesProvider.overrideWith(_ReferencesController.new),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AttendanceSummaryScreen(termIdEnc: 'term')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Дисциплина'), findsOneWidget);
    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('По дисциплинам'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('attendance term filter selects a schedule term', (tester) async {
    final terms = [
      AcademicTerm(
        idEnc: 'term-1',
        name: 'Первый семестр',
        startDate: DateTime(2026, 9),
        endDate: DateTime(2026, 12),
        weeksCount: 15,
        isActive: false,
      ),
      AcademicTerm(
        idEnc: 'term-2',
        name: 'Второй семестр',
        startDate: DateTime(2027, 1),
        endDate: DateTime(2027, 5),
        weeksCount: 15,
        isActive: true,
      ),
    ];
    AcademicTerm? selected;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceSummaryRepositoryProvider.overrideWithValue(
            _SummaryRepository(),
          ),
          scheduleReferencesProvider.overrideWith(_ReferencesController.new),
        ],
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AttendanceSummaryScreen(
              termIdEnc: terms.first.idEnc,
              terms: terms,
              onTermSelected: (term) => selected = term,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Второй семестр').last);
    await tester.pumpAndSettle();
    expect(selected?.idEnc, 'term-2');
    expect(tester.takeException(), isNull);
  });
}
