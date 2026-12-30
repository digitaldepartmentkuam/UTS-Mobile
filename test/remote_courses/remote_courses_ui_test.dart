import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/remote_courses/application/remote_courses_providers.dart';
import 'package:flutter_application_1/features/student/remote_courses/application/remote_work_controller.dart';
import 'package:flutter_application_1/features/student/remote_courses/data/remote_course_dto.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course.dart';
import 'package:flutter_application_1/features/student/remote_courses/domain/remote_course_failure.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/remote_courses_screen.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/remote_work_screen.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/widgets/remote_work_answer_form.dart';
import 'package:flutter_application_1/features/student/remote_courses/presentation/widgets/remote_work_attachments.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/localized_app.dart';
import 'contract_fixtures.dart';
import 'remote_courses_fake.dart';

void main() {
  late FakeRemoteCoursesRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeRemoteCoursesRepository();
    container = ProviderContainer.test(
      overrides: [
        remoteCoursesRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  Future<void> pump(
    WidgetTester tester,
    Widget screen, [
    String locale = 'en',
  ]) => tester.pumpWidget(
    localizedTestApp(
      home: screen,
      locale: Locale(locale),
      container: container,
    ),
  );

  testWidgets('loading, empty, refresh and gateway refusal', (tester) async {
    final pending = Completer<List<RemoteCourse>>();
    repository.onCourses = () => pending.future;
    await pump(tester, const RemoteCoursesScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('You have no distance courses yet.'), findsOneWidget);
    repository.onCourses = () =>
        throw const RemoteFailure(RemoteFailureKind.unavailable);
    await tester.drag(find.byType(ListView), const Offset(0, 380));
    await tester.pumpAndSettle();
    expect(repository.courseReads, 2);
    expect(
      find.text('Distance courses are unavailable in the mobile app.'),
      findsWidgets,
    );
  });

  testWidgets(
    'successful refresh returns an unidentified course to the updated list',
    (tester) async {
      final course = (payload('F04') as List).first as Map;
      repository.onCourses = () => remoteCoursesFromJson([
        {
          ...course,
          'courseID_Enc': null,
          'teacherName': 'Старый преподаватель',
        },
      ]);
      await pump(tester, const RemoteCoursesScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Математика'));
      await tester.pumpAndSettle();
      expect(find.text('Distance course'), findsOneWidget);
      repository.onCourses = () => remoteCoursesFromJson([
        {...course, 'courseID_Enc': null, 'teacherName': 'Новый преподаватель'},
      ]);
      await tester.drag(
        find.byType(ListView).hitTestable(),
        const Offset(0, 380),
      );
      await tester.pumpAndSettle();
      expect(repository.courseReads, 2);
      expect(find.text('Distance course'), findsNothing);
      expect(find.textContaining('Новый преподаватель'), findsOneWidget);
      expect(find.textContaining('Старый преподаватель'), findsNothing);
    },
  );

  testWidgets(
    'a reused attachment tile drops old paths on source and id changes',
    (tester) async {
      const fileA = RemoteFile('a', 'a.pdf', 'application/pdf', 10);
      const fileB = RemoteFile('b', 'b.pdf', 'application/pdf', 10);
      final requests = <(String?, bool)>[];
      repository.onDownload = (file, source) async {
        requests.add((file.id, source));
        return 'local-attachment';
      };
      final tile = ValueNotifier<({RemoteFile file, bool submission})>((
        file: fileA,
        submission: false,
      ));
      addTearDown(tile.dispose);
      await pump(
        tester,
        Scaffold(
          body: ValueListenableBuilder(
            valueListenable: tile,
            builder: (_, value, _) =>
                RemoteAttachmentTile(value.file, submission: value.submission),
          ),
        ),
      );
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      tile.value = (file: fileA, submission: true);
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsNothing);
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      tile.value = (file: fileB, submission: true);
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsNothing);
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();
      expect(requests, [('a', false), ('a', true), ('b', true)]);
    },
  );

  testWidgets('a missing picker file leaves the two readable files selected', (
    tester,
  ) async {
    final root = await tester.runAsync(
      () => Directory.systemTemp.createTemp('t36-picker-'),
    );
    addTearDown(() => root!.delete(recursive: true));
    final picked = await tester.runAsync(() async {
      final first = await File.fromUri(root!.uri.resolve('first.pdf'))
          .writeAsString('first');
      final last = await File.fromUri(root.uri.resolve('last.pdf'))
          .writeAsString('last');
      return [
        XFile(first.path),
        XFile(File.fromUri(root.uri.resolve('missing.pdf')).path),
        XFile(last.path),
      ];
    });
    const id = 'enc-assignment-1';
    await pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: RemoteWorkAnswerForm(
            id: id,
            work: remoteWorkFromJson(payload('F06')),
            send: 'Send',
            confirm: () async => true,
            pickFiles: () async => picked!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('remote-choose-files'));
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pump();
    for (var attempt = 0; attempt < 50; attempt++) {
      if (container.read(remoteWorkControllerProvider(id)).files.length == 2) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(
      container
          .read(remoteWorkControllerProvider(id))
          .files
          .map((file) => file.name),
      ['first.pdf', 'last.pdf'],
    );
    expect(find.text('first.pdf'), findsOneWidget);
    expect(find.text('last.pdf'), findsOneWidget);
    expect(find.text('missing.pdf'), findsNothing);
  });

  testWidgets(
    'subject failure keeps course, overdue row is tappable, closed row is disabled',
    (tester) async {
      repository.subjectError = const RemoteFailure(RemoteFailureKind.network);
      await pump(tester, const RemoteCoursesScreen());
      await tester.pumpAndSettle();
      expect(find.text('Some subject names are unavailable.'), findsOneWidget);
      await tester.tap(find.text('Subject unavailable'));
      await tester.pumpAndSettle();

      final overdue = find.textContaining('Overdue');
      expect(overdue, findsOneWidget);
      final row = find
          .ancestor(of: overdue, matching: find.byType(ListTile))
          .first;
      expect(tester.widget<ListTile>(row).onTap, isNotNull);
      final week = find.text('Week 5');
      await tester.ensureVisible(week);
      await tester.tap(week);
      await tester.pumpAndSettle();
      final closed = find
          .ancestor(
            of: find.textContaining('Not open yet'),
            matching: find.byType(ListTile),
          )
          .first;
      expect(tester.widget<ListTile>(closed).onTap, isNull);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    },
  );

  for (final language in ['ru', 'kk', 'en']) {
    testWidgets('course fits 320 dp at 200% in $language', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final l = lookupAppLocalizations(Locale(language));
      await pump(
        tester,
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: const RemoteCoursesScreen(),
        ),
        language,
      );
      await tester.pumpAndSettle();
      expect(find.text(l.remoteCourses), findsOneWidget);
      expect(find.text('Математика'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'returned work shows zero, history and a text reply with keyboard open',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      repository.workFixture = 'F12';
      await pump(
        tester,
        const RemoteWorkScreen(id: 'enc-assignment-1', subject: 'Математика'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Score 0'), findsOneWidget);
      final text = find.byKey(const Key('remote-answer-text'));
      await tester.scrollUntilVisible(
        text,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(text, 'Исправленный ответ');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      final history = find.text('Submission history');
      await tester.scrollUntilVisible(
        history,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.text('Attempt 1'), findsOneWidget);
    },
  );

  testWidgets('file-only shows picker and rules without a text field', (
    tester,
  ) async {
    repository.workFixture = 'F06';
    await pump(
      tester,
      const RemoteWorkScreen(id: 'enc-assignment-1', subject: 'Математика'),
    );
    await tester.pumpAndSettle();
    final files = find.byKey(const Key('remote-choose-files'));
    await tester.scrollUntilVisible(
      files,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(files, findsOneWidget);
    expect(find.byKey(const Key('remote-answer-text')), findsNothing);
    expect(find.textContaining('Up to 20 files'), findsOneWidget);
  });

  testWidgets(
    'accept prompts, updates server detail and shows the localized result',
    (tester) async {
      repository.workFixture = 'F10';
      await pump(
        tester,
        const RemoteWorkScreen(id: 'enc-assignment-1', subject: 'Математика'),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('remote-accept'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repository.accepts, 0);
      await tester.tap(find.widgetWithText(FilledButton, 'Accept work').last);
      await tester.pumpAndSettle();
      expect(repository.accepts, 1);
      expect(find.text('Reviewed work accepted.'), findsOneWidget);
      expect(find.text('Score 82'), findsOneWidget);
    },
  );
}
