import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/attendance/presentation/attendance_summary_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_references_controller.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';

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

  for (final size in const [
    Size(320, 640),
    Size(740, 360),
    Size(800, 1024),
    Size(1280, 800),
  ]) {
    testWidgets('attendance history fits $size with enlarged text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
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
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const Scaffold(
              body: AttendanceSummaryScreen(termIdEnc: 'term'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final history = find.text('История');
      await tester.scrollUntilVisible(
        history,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(history);
      await tester.pumpAndSettle();
      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.date_range_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows the semester beside the attendance ring', (tester) async {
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
              termIdEnc: 'term-2',
              termName: 'Второй семестр',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text('Второй семестр'), findsOneWidget);
    expect(find.byKey(const Key('attendance-ring')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
