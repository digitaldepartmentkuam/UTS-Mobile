import 'package:flutter_application_1/l10n/app_localizations.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';

import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_failure.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_repository.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_details_screen.dart';

import 'syllabus_fixture.dart';

/// Фейковый репозиторий: поведение задаётся по номеру вызова.
class _FakeSyllabusRepository implements SyllabusRepository {
  _FakeSyllabusRepository(this._onGet);

  final Future<SyllabusDetails> Function(int call) _onGet;
  int calls = 0;

  @override
  Future<List<SyllabusListItem>> listSyllabi() async => const [];

  @override
  Future<StudentSyllabusList> listPlan({int? semester}) async =>
      const StudentSyllabusList();

  @override
  Future<SyllabusDetails> getSyllabus(String syllabusIdEnc) {
    calls++;
    return _onGet(calls);
  }
}

Widget _app(_FakeSyllabusRepository repository, {String? enrollmentTypeId}) {
  return ProviderScope(
    overrides: [syllabusRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: SyllabusDetailsScreen(
        syllabusId: 'syl-1',
        subject: 'Экономика',
        enrollmentTypeId: enrollmentTypeId,
      ),
    ),
  );
}

/// Раскрывает раздел «Выписка из учебного плана», который по умолчанию свёрнут.
Future<void> _openPlanSection(WidgetTester tester) async {
  final title = find.text('2. Выписка из учебного плана');
  await tester.ensureVisible(title);
  await tester.tap(title);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'each syllabus key is released after its last listener closes',
    () async {
      final repository = _FakeSyllabusRepository(
        (_) async => syntheticDetails(),
      );
      final container = ProviderContainer(
        overrides: [syllabusRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final first = syllabusDetailsProvider('first');
      final second = syllabusDetailsProvider('second');
      final firstListener = container.listen(first, (_, _) {});
      final secondListener = container.listen(second, (_, _) {});
      final firstDetails = await container.read(first.future);
      final secondDetails = await container.read(second.future);
      expect(firstDetails, isNot(same(secondDetails)));
      firstListener.close();
      await container.pump();
      expect(container.exists(first), isFalse);
      expect(await container.read(second.future), same(secondDetails));
      expect(repository.calls, 2);
      final reopened = container.listen(first, (_, _) {});
      expect(await container.read(first.future), isNot(same(firstDetails)));
      expect(repository.calls, 3);
      reopened.close();
      secondListener.close();
    },
  );

  test('session cache invalidation drops a pending syllabus result', () async {
    final pending = Completer<SyllabusDetails>();
    final newDetails = syntheticDetails();
    final repository = _FakeSyllabusRepository(
      (call) => call == 1 ? pending.future : Future.value(newDetails),
    );
    final container = ProviderContainer(
      overrides: [syllabusRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final clearCache = Provider<void Function()>(
      (ref) =>
          () => invalidateUserSessionCache(ref),
    );
    final details = syllabusDetailsProvider('same-id');
    final listener = container.listen(details, (_, _) {});
    expect(repository.calls, 1);
    container.read(clearCache)();
    expect(await container.read(details.future), same(newDetails));
    pending.complete(syntheticDetails());
    await container.pump();
    expect(container.read(details).requireValue, same(newDetails));
    listener.close();
  });

  testWidgets('rebuilding active syllabus details keeps the loaded request', (
    tester,
  ) async {
    final repository = _FakeSyllabusRepository((_) async => syntheticDetails());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(repository.calls, 1);
  });

  testWidgets('shows a loading indicator while the syllabus is loading', (
    tester,
  ) async {
    final completer = Completer<SyllabusDetails>();
    final repository = _FakeSyllabusRepository((_) => completer.future);

    await tester.pumpWidget(_app(repository, enrollmentTypeId: syntheticTypeA));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(syntheticDetails());
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('network error shows a message and Retry loads again', (
    tester,
  ) async {
    final repository = _FakeSyllabusRepository((call) async {
      if (call == 1) {
        throw const SyllabusFailure(SyllabusFailureKind.network);
      }
      return syntheticDetails();
    });

    await tester.pumpWidget(_app(repository, enrollmentTypeId: syntheticTypeA));
    await tester.pumpAndSettle();

    expect(
      find.text('Нет соединения с сервером. Проверьте интернет.'),
      findsOneWidget,
    );
    expect(repository.calls, 1);

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(
      find.text('Нет соединения с сервером. Проверьте интернет.'),
      findsNothing,
    );
    expect(find.text('Экономика'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('401 shows the session-expired message', (tester) async {
    final repository = _FakeSyllabusRepository(
      (_) async => throw const SyllabusFailure(
        SyllabusFailureKind.unauthorized,
        statusCode: 401,
      ),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(
      find.text('Сессия истекла. Войдите в приложение заново.'),
      findsOneWidget,
    );
  });

  testWidgets('does not render an enrollment type selector block', (
    tester,
  ) async {
    final repository = _FakeSyllabusRepository((_) async => syntheticDetails());

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Тип зачисления'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);

    await _openPlanSection(tester);
    expect(find.text('1 курс · 1 семестр'), findsOneWidget);
    expect(find.text('2 курс · 1 семестр'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('known enrollment type shows only its own plan entry', (
    tester,
  ) async {
    final repository = _FakeSyllabusRepository((_) async => syntheticDetails());

    await tester.pumpWidget(_app(repository, enrollmentTypeId: syntheticTypeA));
    await tester.pumpAndSettle();
    await _openPlanSection(tester);

    expect(find.text('Тип зачисления'), findsNothing);
    expect(find.text('1 курс · 1 семестр'), findsOneWidget);
    expect(find.text('2 курс · 1 семестр'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
