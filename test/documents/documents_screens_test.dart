import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/application/signing_controller.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_failure.dart';
import 'package:flutter_application_1/features/student/documents/presentation/document_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/ecp_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/service_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/signing_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/localized_app.dart';
import 'documents_fixture.dart';

late FakeDocumentsRepository _repository;
late MemorySigningStore _store;
late List<Uri> _links;

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('ru'),
  bool settle = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(400, 1600);
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      documentsRepositoryProvider.overrideWithValue(_repository),
      signingSessionStoreProvider.overrideWithValue(_store),
      documentFilesProvider.overrideWithValue(MemoryDocumentFiles()),
      documentsAccountProvider.overrideWithValue(() => 'student'),
      documentsYearProvider.overrideWithValue(2026),
      documentsCampusTimeProvider.overrideWithValue(
        (moment) => moment.toUtc().add(const Duration(hours: 5)),
      ),
      signingLinkLauncherProvider.overrideWithValue((uri) async {
        _links.add(uri);
        return true;
      }),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    localizedTestApp(container: container, locale: locale, home: home),
  );
  if (settle) await tester.pumpAndSettle();
  return container;
}

Widget _document([String id = 'doc-1']) =>
    DocumentScreen(id: id, onResubmit: (_, _) async {});

int _calls(String prefix) =>
    _repository.calls.where((call) => call.startsWith(prefix)).length;

void main() {
  setUp(() {
    _repository = FakeDocumentsRepository();
    _store = MemorySigningStore();
    _links = [];
  });

  group('services', () {
    testWidgets('groups, the new mark and the reason of a closed one', (
      tester,
    ) async {
      _repository
        ..summary = {'waiting': 0, 'newServices': 1}
        ..partial = true
        ..services = [
          examServiceJson(),
          serviceJson(),
          serviceJson(
            key: 'later',
            title: 'Заявление на практику',
            kind: 'application',
            available: false,
            reason: 'not_open_yet',
            opensOn: '2027-01-12',
          ),
        ];
      await _pump(tester, const DocumentsScreen());
      expect(find.text('Новое для вас'), findsOneWidget);
      expect(find.text('Справки'), findsOneWidget);
      expect(find.text('Заявления'), findsNothing);
      expect(find.text('Пока недоступны'), findsOneWidget);
      expect(find.text('Базы данных'), findsOneWidget);
      // 10:00Z — это 15:00 кампуса.
      expect(find.textContaining('15:00'), findsOneWidget);
      expect(find.textContaining('могут не показываться'), findsOneWidget);
      expect(_repository.calls, contains('seen null'));

      // Открыта одна группа.
      expect(find.text('Заявление на практику'), findsNothing);
      await tester.tap(find.text('Пока недоступны'));
      await tester.pumpAndSettle();
      expect(find.text('Базы данных'), findsNothing);
      expect(find.textContaining('Откроется 12 янв.'), findsOneWidget);

      await tester.tap(find.text('Заявление на практику'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceScreen), findsNothing);
    });

    testWidgets('the number goes after the list, the mark after opening', (
      tester,
    ) async {
      _repository
        ..summary = {'waiting': 0, 'newServices': 1}
        ..services = [serviceJson(isNew: true)];
      final container = await _pump(tester, const DocumentsScreen());
      expect(_calls('summary'), 2);
      _repository.summary = {'waiting': 0, 'newServices': 0};
      container.invalidate(documentsSummaryProvider);
      await tester.pumpAndSettle();
      expect(find.text('Услуги'), findsOneWidget);
      expect(find.text('Новое для вас'), findsOneWidget);

      _repository.services = [serviceJson()];
      await tester.tap(find.text('Справка с места учёбы'));
      await tester.pumpAndSettle();
      expect(_repository.calls, contains('seen template:one'));
      await tester.tap(find.byKey(const Key('universal-header-back')));
      await tester.pumpAndSettle();
      expect(find.text('Новое для вас'), findsNothing);
    });

    testWidgets('a refused seen is silent', (tester) async {
      _repository
        ..services = [serviceJson()]
        ..failures['seen'] = const DocumentsFailure(
          DocumentsFailureKind.unavailable,
        );
      await _pump(tester, const DocumentsScreen());
      expect(find.text('Справка с места учёбы'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('search appears from nine services', (tester) async {
      _repository.services = [
        for (var i = 1; i <= 9; i++) serviceJson(key: '$i', title: 'Услуга $i'),
      ];
      await _pump(tester, const DocumentsScreen());
      await tester.enterText(find.byKey(const Key('documents-search')), '7');
      await tester.pumpAndSettle();
      expect(find.text('Услуга 7'), findsOneWidget);
      expect(find.text('Услуга 1'), findsNothing);
    });
  });

  group('form', () {
    testWidgets('a certificate is ordered with the entered values only', (
      tester,
    ) async {
      _repository
        ..services = [serviceJson()]
        ..documents = {'doc-1': documentJson(kind: 'certificate')};
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.text('Справка с места учёбы'));
      await tester.pumpAndSettle();
      expect(find.text('Действует 30 дней'), findsOneWidget);

      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Заполните поле'), findsOneWidget);
      expect(_calls('submit'), 0);

      await tester.enterText(find.byType(TextFormField), ' в банк ');
      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(_repository.calls, contains('submit template-one {Куда: в банк}'));
      expect(find.byType(DocumentScreen), findsOneWidget);
      expect(find.text('Готовится'), findsOneWidget);
      expect(_calls('start'), 0);
    });

    testWidgets('problems are shown and block sending', (tester) async {
      _repository
        ..services = [serviceJson()]
        ..form = formJson(problems: ['Не указан ИИН']);
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.text('Справка с места учёбы'));
      await tester.pumpAndSettle();
      expect(find.text('Не указан ИИН'), findsOneWidget);
      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(_calls('submit'), 0);
    });

    testWidgets('a lost answer asks to check before sending again', (
      tester,
    ) async {
      _repository
        ..services = [serviceJson()]
        ..failures['submit'] = const DocumentsFailure(
          DocumentsFailureKind.timeout,
        );
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.text('Справка с места учёбы'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'в банк');
      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Проверьте «Мои документы»'), findsOneWidget);
    });

    testWidgets('an appeal goes through grades and leads to signing', (
      tester,
    ) async {
      _repository
        ..services = [examServiceJson(kind: 'appeal')]
        ..documents = {'doc-exam': documentJson(id: 'doc-exam', canSign: true)};
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.text('Заявление на пересдачу экзамена'));
      await tester.pumpAndSettle();
      expect(find.textContaining('могут и понизить'), findsOneWidget);
      expect(find.byKey(const Key('documents-preview')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('documents-reason')),
        'коротко',
      );
      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(_calls('submitExam'), 0);

      await tester.enterText(
        find.byKey(const Key('documents-reason')),
        'Не согласен с оценкой',
      );
      await tester.tap(find.byKey(const Key('documents-submit')));
      await tester.pumpAndSettle();
      expect(
        _repository.calls,
        contains('submitExam appeal Не согласен с оценкой'),
      );
      expect(_calls('form'), 0);
      expect(find.byType(SigningScreen), findsOneWidget);
      expect(_calls('start'), 0);
    });
  });

  group('my documents', () {
    testWidgets('open first when something waits for the signature', (
      tester,
    ) async {
      _repository
        ..summary = {'waiting': 1, 'newServices': 0}
        ..sections = {
          DocumentSection.waiting: [documentJson(canSign: true)],
          DocumentSection.active: [documentJson(id: 'b', title: 'В пути')],
          DocumentSection.closed: [
            documentJson(
              id: 'c',
              title: 'Отказанное',
              status: 'rejected',
              closed: {'as': 'x', 'byName': 'Декан', 'reason': 'Нет мест'},
            ),
          ],
        };
      await _pump(tester, const DocumentsScreen());
      expect(find.text('Мои документы · 1'), findsOneWidget);
      expect(find.text('Ждут вашей подписи'), findsOneWidget);
      expect(find.text('Ждёт вашей подписи · 28 дек. 11:56'), findsOneWidget);
      expect(find.text('ЭЦП привязана'), findsOneWidget);
      expect(find.text('Готовые'), findsNothing);
      // Код документа — только внутри документа.
      expect(find.textContaining('UTS-'), findsNothing);
      expect(find.text('В пути'), findsNothing);
      // У кого документ сейчас, видно прямо в списке.
      await tester.tap(find.text('В работе'));
      await tester.pumpAndSettle();
      expect(find.text('На рассмотрении · Ахметова Динара'), findsOneWidget);
      await tester.tap(find.text('Отозванные и отказы'));
      await tester.pumpAndSettle();
      expect(find.text('Отказанное'), findsOneWidget);
      expect(find.text('Заявление на практику'), findsNothing);
      // Повторное нажатие сворачивает всё.
      await tester.tap(find.text('Отозванные и отказы'));
      await tester.pumpAndSettle();
      expect(find.text('Отказанное'), findsNothing);
      expect(_calls('services'), 0);
    });

    testWidgets('coming back to the app shows what has changed', (
      tester,
    ) async {
      void background() {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      _repository
        ..summary = {'waiting': 1, 'newServices': 0}
        ..sections = {
          DocumentSection.active: [documentJson()],
        }
        ..documents = {'doc-1': documentJson()};
      await _pump(tester, const DocumentsScreen());
      expect(find.text('В работе'), findsOneWidget);
      _repository.sections = {
        DocumentSection.done: [documentJson(status: 'signed')],
      };
      background();
      await tester.pumpAndSettle();
      expect(find.text('В работе'), findsNothing);
      expect(find.text('Готовые'), findsOneWidget);

      await tester.tap(find.text('Заявление на практику'));
      await tester.pumpAndSettle();
      expect(find.text('На рассмотрении'), findsOneWidget);
      _repository.documents = {'doc-1': documentJson(status: 'signed')};
      background();
      await tester.pumpAndSettle();
      expect(find.text('Подписан'), findsOneWidget);
    });

    testWidgets('a document of another year shows the year', (tester) async {
      _repository
        ..summary = {'waiting': 1, 'newServices': 0}
        ..sections = {
          DocumentSection.done: [
            {
              ...documentJson(status: 'signed'),
              'createdAtUtc': '2025-12-28T06:56:25Z',
            },
          ],
        };
      await _pump(tester, const DocumentsScreen());
      expect(find.textContaining('2025'), findsOneWidget);
    });

    testWidgets('one failed section does not hide the others', (tester) async {
      _repository
        ..summary = {'waiting': 1, 'newServices': 0}
        ..sections = {
          DocumentSection.waiting: [documentJson(canSign: true)],
        };
      final container = await _pump(tester, const DocumentsScreen());
      _repository.failures['list'] = const DocumentsFailure(
        DocumentsFailureKind.unavailable,
      );
      container.invalidate(documentSectionProvider(DocumentSection.done));
      await tester.pumpAndSettle();
      expect(find.text('Заявление на практику'), findsOneWidget);
      expect(find.text('Документы временно недоступны'), findsOneWidget);
    });

    testWidgets('the next page is added without repeats', (tester) async {
      _repository
        ..summary = {'waiting': 1, 'newServices': 0}
        ..sections = {
          DocumentSection.done: [
            for (var i = 0; i < 21; i++)
              documentJson(id: '$i', title: 'Документ $i', status: 'signed'),
          ],
        };
      final container = await _pump(tester, const DocumentsScreen());
      final done = documentSectionProvider(DocumentSection.done);
      expect(container.read(done).value!.items, hasLength(20));
      await container.read(done.notifier).loadMore();
      expect(container.read(done).value!.items, hasLength(21));
      expect(container.read(done).value!.hasMore, isFalse);
    });

    testWidgets('empty state leads to the services', (tester) async {
      _repository.services = [serviceJson()];
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.byKey(const Key('documents-tab-mine')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выбрать услугу'));
      await tester.pumpAndSettle();
      expect(find.text('Справка с места учёбы'), findsOneWidget);
    });
  });

  testWidgets('a document shows who has signed and whose turn it is', (
    tester,
  ) async {
    _repository.documents = {
      'doc-1': documentJson(
        signatures: [
          {
            ...signatureJson(name: 'Иванов Иван', role: 'Куратор', now: false),
            'signedAtUtc': '2026-12-28T07:56:25Z',
          },
          signatureJson(name: 'Ахметова Динара', role: 'Декан', now: true),
          signatureJson(name: 'Нурланов Нурлан', role: 'Проректор', now: false),
        ],
      ),
    };
    await _pump(tester, _document());
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('Подписано 28 дек. 12:56'), findsOneWidget);
    expect(find.text('Подписывает сейчас'), findsOneWidget);
    expect(find.text('В очереди'), findsOneWidget);
    // Код убран из списка, но остаётся здесь.
    expect(find.text('UTS-7KQ4-M9XP'), findsOneWidget);
  });

  testWidgets('warns when the ECP belongs to another name', (tester) async {
    Map<String, Object?> signed(String name, Object? ecp) => {
      ...signatureJson(name: name, role: 'Декан'),
      'signedAtUtc': '2026-12-28T07:56:25Z',
      'ecp': ecp,
    };
    _repository.documents = {
      'doc-1': documentJson(
        signatures: [
          signed('Ахметова Динара', {
            'ownerName': 'ИВАНОВА АННА',
            'ownerMatches': false,
          }),
          signed('Нурланов Нурлан', {
            'ownerName': 'НУРЛАНОВ НУРЛАН',
            'ownerMatches': true,
          }),
          signed('Иванов Иван', null),
        ],
      ),
    };
    await _pump(tester, _document());
    expect(
      find.text('Имя в ЭЦП не совпадает с подписантом: ИВАНОВА АННА'),
      findsOneWidget,
    );
    expect(find.textContaining('не совпадает'), findsOneWidget);
  });

  group('document', () {
    testWidgets('withdraws after a confirmation', (tester) async {
      _repository.documents = {'doc-1': documentJson(canWithdraw: true)};
      await _pump(tester, _document());
      expect(find.text('На рассмотрении'), findsOneWidget);
      expect(find.byKey(const Key('documents-sign')), findsNothing);
      await tester.tap(find.byKey(const Key('documents-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Отказать'), findsNothing);
      await tester.tap(find.text('Отозвать'));
      await tester.pumpAndSettle();
      expect(_calls('withdraw'), 0);
      await tester.tap(find.byKey(const Key('documents-dialog-confirm')));
      await tester.pumpAndSettle();
      expect(_repository.calls, contains('withdraw doc-1 null'));
    });

    testWidgets('refusing needs a reason', (tester) async {
      _repository.documents = {
        'doc-1': documentJson(canSign: true, isAuthor: false),
      };
      await _pump(tester, _document());
      await tester.tap(find.byKey(const Key('documents-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отказать'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('documents-dialog-confirm')));
      await tester.pumpAndSettle();
      expect(_calls('reject'), 0);
      await tester.enterText(
        find.byKey(const Key('documents-dialog-reason')),
        'Не моё',
      );
      await tester.tap(find.byKey(const Key('documents-dialog-confirm')));
      await tester.pumpAndSettle();
      expect(_repository.calls, contains('reject doc-1 Не моё'));
    });

    testWidgets('sharing exists only for the signed file', (tester) async {
      _repository.documents = {
        'doc-1': documentJson(
          kind: 'certificate',
          status: 'signed',
          hasCard: true,
          validUntil: '2027-01-27',
        ),
        'doc-2': documentJson(id: 'doc-2', status: 'signed'),
      };
      await _pump(tester, _document());
      expect(find.text('Готова'), findsOneWidget);
      expect(find.textContaining('Действует до 27 янв.'), findsOneWidget);
      expect(find.byKey(const Key('documents-share')), findsOneWidget);
      await _pump(tester, _document('doc-2'));
      expect(find.text('Подписан'), findsOneWidget);
      expect(find.byKey(const Key('documents-share')), findsNothing);
    });

    testWidgets('an unknown status is shown without actions', (tester) async {
      _repository.documents = {
        'doc-1': documentJson(
          kind: 'contract',
          status: 'frozen',
          canSign: true,
          canWithdraw: true,
        ),
      };
      await _pump(tester, _document());
      expect(find.text('В работе'), findsOneWidget);
      expect(find.byKey(const Key('documents-sign')), findsNothing);
      expect(find.byKey(const Key('documents-menu')), findsNothing);
    });

    testWidgets('no sign button when signing is switched off', (tester) async {
      _repository
        ..documents = {'doc-1': documentJson(canSign: true)}
        ..ecp = ecpJson(enabled: false);
      await _pump(tester, _document());
      expect(find.byKey(const Key('documents-sign')), findsNothing);
      expect(find.textContaining('выключена'), findsOneWidget);
    });
  });

  group('signing', () {
    testWidgets('consent, eGov mobile, then the document without a refresh', (
      tester,
    ) async {
      _repository
        ..documents = {'doc-1': documentJson(canSign: true)}
        ..starts = [
          operation(SigningStatus.waiting, mobileLink: 'https://egov.test/1'),
        ]
        ..polls = [operation(SigningStatus.scanned)];
      await _pump(tester, _document());
      await tester.tap(find.byKey(const Key('documents-sign')));
      await tester.pumpAndSettle();
      expect(find.textContaining('отменить её нельзя'), findsOneWidget);
      expect(find.textContaining('SIGEX'), findsOneWidget);
      expect(find.textContaining('ОСПАНОВ АЙДАР'), findsOneWidget);

      // Без отметки ничего не начинается.
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pump();
      expect(_calls('start'), 0);

      await tester.tap(find.byKey(const Key('documents-signing-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pumpAndSettle();
      expect(_links.single.toString(), 'https://egov.test/1');
      expect(find.text('Подтвердите в eGov mobile'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Открыто в eGov mobile'), findsOneWidget);

      _repository
        ..polls = [operation(SigningStatus.signed)]
        ..documents = {'doc-1': documentJson()};
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(SigningScreen), findsNothing);
      expect(find.text('На рассмотрении'), findsOneWidget);
      expect(_calls('start'), 1);
    });

    testWidgets('only an https link leaves the app', (tester) async {
      _repository.starts = [
        operation(SigningStatus.waiting, mobileLink: 'intent://egov.test/1'),
      ];
      await _pump(tester, const SigningScreen(documentId: 'doc-1'));
      await tester.tap(find.byKey(const Key('documents-signing-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pumpAndSettle();
      expect(_calls('start'), 1);
      expect(_links, isEmpty);
    });

    testWidgets('another person\'s key: the reason is shown', (tester) async {
      _repository
        ..starts = [operation(SigningStatus.waiting)]
        ..polls = [
          operation(SigningStatus.failed, error: 'Это ЭЦП другого человека'),
        ];
      await _pump(tester, const SigningScreen(documentId: 'doc-1'));
      await tester.tap(find.byKey(const Key('documents-signing-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Подпись не принята'), findsOneWidget);
      expect(find.text('Это ЭЦП другого человека'), findsOneWidget);

      // Начать заново — снова с согласия.
      await tester.tap(find.text('Начать заново'));
      await tester.pumpAndSettle();
      final consent = tester.widget<CheckboxListTile>(
        find.byKey(const Key('documents-signing-consent')),
      );
      expect(consent.value, isFalse);
    });

    testWidgets('lost connection keeps asking', (tester) async {
      _repository
        ..starts = [operation(SigningStatus.waiting)]
        ..polls = [
          const DocumentsFailure(DocumentsFailureKind.network),
          operation(SigningStatus.scanned),
        ];
      await _pump(tester, const SigningScreen(documentId: 'doc-1'));
      await tester.tap(find.byKey(const Key('documents-signing-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.textContaining('Нет связи'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Открыто в eGov mobile'), findsOneWidget);
    });

    testWidgets('after a restart the unfinished signature is offered', (
      tester,
    ) async {
      await _store.write(
        'student',
        SigningSession(
          documentId: 'doc-1',
          title: 'Заявление',
          operation: operation(SigningStatus.waiting),
        ),
      );
      _repository.polls = [operation(SigningStatus.scanned)];
      await _pump(tester, const DocumentsScreen());
      await tester.tap(find.byKey(const Key('documents-unfinished-signing')));
      await tester.pumpAndSettle();
      expect(find.text('Открыто в eGov mobile'), findsOneWidget);
      expect(_calls('start'), 0);
    });

    testWidgets('a binding that ended without the app is not offered', (
      tester,
    ) async {
      await _store.write(
        'student',
        SigningSession(operation: operation(SigningStatus.waiting)),
      );
      _repository.polls = [
        const DocumentsFailure(DocumentsFailureKind.operationNotFound),
      ];
      await _pump(tester, const DocumentsScreen());
      expect(
        find.byKey(const Key('documents-unfinished-signing')),
        findsNothing,
      );
      expect(_store.saved, isEmpty);
    });

    testWidgets('a signature refused without the app tells the reason', (
      tester,
    ) async {
      await _store.write(
        'student',
        SigningSession(
          documentId: 'doc-1',
          operation: operation(SigningStatus.waiting),
        ),
      );
      _repository.polls = [
        operation(SigningStatus.failed, error: 'Это ЭЦП другого человека'),
      ];
      await _pump(tester, const DocumentsScreen());
      expect(
        find.text('Подпись не принята. Это ЭЦП другого человека'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('documents-unfinished-signing')),
        findsNothing,
      );
    });

    testWidgets('a second signature is not offered while one is alive', (
      tester,
    ) async {
      _repository
        ..starts = [operation(SigningStatus.waiting)]
        ..polls = [operation(SigningStatus.waiting)];
      final container = await _pump(tester, const SizedBox());
      await container
          .read(signingProvider.notifier)
          .begin(documentId: 'first', title: 'Первое');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const SigningScreen(documentId: 'second'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('documents-signing-busy')), findsOneWidget);
      expect(find.text('Первое'), findsOneWidget);
      expect(find.byKey(const Key('documents-signing-start')), findsNothing);
    });

    testWidgets('an unbound ECP leads to binding and back to the document', (
      tester,
    ) async {
      _repository
        ..documents = {'doc-1': documentJson(canSign: true)}
        ..ecp = ecpJson(state: 'none')
        ..starts = [operation(SigningStatus.waiting)]
        ..polls = [operation(SigningStatus.signed)];
      await _pump(tester, _document());
      await tester.tap(find.byKey(const Key('documents-sign')));
      await tester.pumpAndSettle();
      expect(find.byType(EcpScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('documents-ecp-bind')));
      await tester.pumpAndSettle();
      // Привязка не подписывает документ.
      expect(find.textContaining('отменить её нельзя'), findsNothing);
      await tester.tap(find.byKey(const Key('documents-signing-consent')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('documents-signing-start')));
      await tester.pumpAndSettle();
      expect(_repository.calls, contains('start null'));

      _repository.ecp = ecpJson();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      // Дальше — согласие уже на подпись документа.
      expect(find.byType(EcpScreen), findsNothing);
      expect(find.textContaining('отменить её нельзя'), findsOneWidget);
    });

    testWidgets('a binding under review explains itself', (tester) async {
      _repository.ecp = ecpJson(state: 'pending', text: 'Проверит деканат');
      await _pump(tester, const EcpScreen());
      expect(find.text('Ждёт проверки сотрудником'), findsOneWidget);
      expect(find.text('Проверит деканат'), findsOneWidget);
      expect(find.byKey(const Key('documents-ecp-bind')), findsNothing);
    });
  });

  for (final locale in ['ru', 'kk', 'en']) {
    testWidgets('narrow screen with large text, $locale', (tester) async {
      _repository
        ..summary = {'waiting': 1, 'newServices': 3}
        ..services = [
          examServiceJson(kind: 'appeal'),
          serviceJson(available: false, reason: 'signing_unavailable'),
        ]
        ..sections = {
          DocumentSection.waiting: [
            documentJson(canSign: true, canWithdraw: true),
          ],
        }
        ..documents = {'doc-1': documentJson(canSign: true, canWithdraw: true)};
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> show(Widget home) async {
        await _pump(tester, home, locale: Locale(locale));
        tester.view.physicalSize = const Size(320, 640);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await show(const DocumentsScreen());
      await tester.tap(find.byKey(const Key('documents-tab-services')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await show(_document());
      await show(const SigningScreen(documentId: 'doc-1', title: 'Заявление'));
      _repository.ecp = ecpJson(state: 'mismatch');
      await show(const EcpScreen());
    });
  }
}
