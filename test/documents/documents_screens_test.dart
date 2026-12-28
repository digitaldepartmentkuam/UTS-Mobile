import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/data/document_pdf_store.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/presentation/document_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/documents_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/new_document_screen.dart';
import 'package:flutter_application_1/features/student/documents/presentation/signing_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

UtsDocument _document(
  String id, {
  bool canSign = true,
  bool isAuthor = true,
  DocumentStatus status = DocumentStatus.signing,
}) => UtsDocument(
  id: id,
  code: 'UTS-AAAA-BBBB',
  title: 'Договор (тест) $id',
  authorName: 'Студент Тест',
  createdAt: DateTime.utc(2026, 12, 28),
  status: status,
  isAuthor: isAuthor,
  canSign: canSign,
  signatures: const [
    DocumentSignature(
      signerName: 'Студент Тест',
      role: 'Заявитель',
      signedAt: null,
      isMine: true,
    ),
  ],
);

class _Repo implements DocumentsRepository {
  _Repo({this.documents = const [], EcpState? ecp})
    : ecp =
          ecp ??
          const EcpState(
            enabled: true,
            binding: EcpBindingState.confirmed,
            ownerName: 'ТЕСТОВ ТЕСТ',
          );

  List<UtsDocument> documents;
  EcpState ecp;
  SigningState nextState = SigningState.waiting;
  DocumentFailure? failList;
  List<String> problems = const [];

  DateTime? expiresAt;
  DocumentFailure? failState;
  int stateCalls = 0;
  int started = 0;
  final rejected = <String>[];
  Map<String, String>? created;

  @override
  Future<DocumentPage> list({String scope = 'all', int page = 1}) async {
    if (failList != null) throw failList!;
    final items = scope == 'pending'
        ? documents.where((d) => d.canSign).toList()
        : documents;
    return DocumentPage(
      items: items.skip((page - 1) * 20).take(20).toList(),
      total: items.length,
    );
  }

  @override
  Future<UtsDocument> get(String id) async =>
      documents.firstWhere((d) => d.id == id);

  @override
  Future<UtsDocument> reject(String id, String reason) async {
    rejected.add('$id:$reason');
    return get(id);
  }

  @override
  Future<UtsDocument> withdraw(String id) => get(id);

  @override
  Future<Uint8List> original(String id) async => Uint8List(0);

  @override
  Future<Uint8List> signedCopy(String id) async => Uint8List(0);

  @override
  Future<List<DocumentTemplate>> catalog() async => const [
    DocumentTemplate(id: 't1', name: 'Договор (тест)'),
  ];

  @override
  Future<TemplateForm> form(String templateId) async => TemplateForm(
    id: templateId,
    name: 'Договор (тест)',
    fields: const [
      TemplateField(
        name: 'fio',
        label: 'ФИО',
        type: 'text',
        isInput: false,
        value: 'Студент Тест',
      ),
      TemplateField(
        name: 'address',
        label: 'Адрес',
        type: 'text',
        isInput: true,
        required: true,
      ),
    ],
    signers: const ['Ректор: Тестовый Ректор'],
    problems: problems,
  );

  @override
  Future<Uint8List> preview(String id, Map<String, String> values) async =>
      Uint8List(0);

  @override
  Future<UtsDocument> create(String id, Map<String, String> values) async {
    created = values;
    final document = _document('new');
    documents = [...documents, document];
    return document;
  }

  @override
  Future<EcpState> ecpState() async => ecp;

  @override
  Future<SigningSession> startSigning({String? documentId}) async {
    started++;
    return SigningSession(
      id: 's$started',
      state: SigningState.waiting,
      expiresAt: expiresAt,
      mobileLink: 'https://m.egov.kz/mobileSign/?link=x',
    );
  }

  @override
  Future<SigningSession> signingState(String id, {String? documentId}) async {
    stateCalls++;
    if (failState != null) throw failState!;
    if (nextState == SigningState.signed && documentId == null) {
      ecp = const EcpState(
        enabled: true,
        binding: EcpBindingState.confirmed,
        ownerName: 'ТЕСТОВ ТЕСТ',
      );
    }
    return SigningSession(id: id, state: nextState);
  }
}

final _opened = <Uri>[];

Future<void> _pump(WidgetTester tester, Widget home, _Repo repo) async {
  _opened.clear();
  tester.view.physicalSize = const Size(1200, 2800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        documentsRepositoryProvider.overrideWithValue(repo),
        documentPdfStoreProvider.overrideWithValue(
          DocumentPdfStore(
            temporaryDirectory: () async => Directory.systemTemp,
          ),
        ),
        externalLinkProvider.overrideWithValue((uri) async {
          _opened.add(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The signing screen shows an endless progress bar while it waits.
Future<void> _poll(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('lists what waits for the signature apart from the rest', (
    tester,
  ) async {
    final repo = _Repo(
      documents: [
        _document('a'),
        _document('b', canSign: false, status: DocumentStatus.signed),
      ],
    );
    await _pump(tester, const StudentDocumentsScreen(), repo);

    expect(find.text('Ждут вашей подписи'), findsOneWidget);
    expect(find.text('Мои документы'), findsOneWidget);
    expect(find.byKey(const Key('document-a')), findsOneWidget);
    expect(find.byKey(const Key('document-b')), findsOneWidget);
  });

  testWidgets('warns when the EDS name differs from the signer', (
    tester,
  ) async {
    UtsDocument signed(String id, {required bool differs}) => UtsDocument(
      id: id,
      code: 'UTS-AAAA-BBBB',
      title: 'Договор (тест)',
      authorName: 'Студент Тест',
      createdAt: DateTime.utc(2026, 12, 28),
      status: DocumentStatus.signed,
      signatures: [
        DocumentSignature(
          signerName: 'Студент Тест',
          role: 'Заявитель',
          signedAt: DateTime.utc(2026, 12, 28),
          isMine: true,
          ecpOwner: 'ТЕСТОВ ТЕСТ',
          ecpNameDiffers: differs,
        ),
      ],
    );
    final repo = _Repo(
      documents: [signed('a', differs: true), signed('b', differs: false)],
    );

    await _pump(tester, const DocumentScreen(id: 'a'), repo);
    expect(find.text('Имя в ЭЦП не совпадает с подписантом'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const DocumentScreen(id: 'b'), repo);
    expect(find.byKey(const Key('signature-name-differs')), findsNothing);
  });

  testWidgets('says when the section is not open to the app yet', (
    tester,
  ) async {
    final repo = _Repo()
      ..failList = const DocumentFailure(DocumentFailureKind.notForApp);
    await _pump(tester, const StudentDocumentsScreen(), repo);

    expect(find.text('Раздел пока не открыт для приложения'), findsOneWidget);
  });

  testWidgets('a test contract is filled in and sent', (tester) async {
    final repo = _Repo();
    await _pump(tester, const NewDocumentScreen(), repo);
    await tester.tap(find.byKey(const Key('template-t1')));
    await tester.pumpAndSettle();

    FilledButton send() => tester.widget(find.byKey(const Key('form-send')));
    expect(send().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('field-address')), 'Кокшетау');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('form-send')));
    await tester.pumpAndSettle();

    expect(repo.created, {'address': 'Кокшетау'});
    expect(find.byType(DocumentScreen), findsOneWidget);
    expect(find.byKey(const Key('document-sign')), findsOneWidget);
  });

  testWidgets('a problem from the server blocks sending', (tester) async {
    final repo = _Repo()..problems = const ['У вашей группы нет куратора.'];
    await _pump(tester, const DocumentFormScreen(id: 't1'), repo);
    await tester.enterText(find.byKey(const Key('field-address')), 'x');
    await tester.pumpAndSettle();

    expect(find.text('У вашей группы нет куратора.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('form-send'))).onPressed,
      isNull,
    );
  });

  testWidgets('refusing needs a reason and is not offered to the author', (
    tester,
  ) async {
    final repo = _Repo(documents: [_document('a', isAuthor: false)]);
    await _pump(tester, const DocumentScreen(id: 'a'), repo);
    await tester.tap(find.byKey(const Key('document-reject')));
    await tester.pumpAndSettle();
    FilledButton confirm() =>
        tester.widget(find.byKey(const Key('document-reject-confirm')));
    expect(confirm().onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('document-reject-reason')),
      'Нет печати',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('document-reject-confirm')));
    await tester.pumpAndSettle();

    expect(repo.rejected, ['a:Нет печати']);
  });

  testWidgets('signing needs consent, opens eGov mobile once and finishes', (
    tester,
  ) async {
    final repo = _Repo(documents: [_document('a')]);
    await _pump(tester, const SigningScreen(documentId: 'a'), repo);

    FilledButton start() =>
        tester.widget(find.byKey(const Key('signing-start')));
    expect(start().onPressed, isNull);
    await tester.tap(find.byKey(const Key('signing-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('signing-start')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(repo.started, 1);
    expect(_opened.single.host, 'm.egov.kz');
    expect(find.text('Подтвердите в eGov mobile'), findsOneWidget);

    // Opening eGov again does not start a second operation.
    await tester.tap(find.byKey(const Key('signing-open-egov')));
    await tester.pump();
    expect(repo.started, 1);
    expect(_opened.length, 2);

    repo.nextState = SigningState.signed;
    await _poll(tester);

    expect(find.text('Подпись получена'), findsOneWidget);
    expect(find.byKey(const Key('signing-done')), findsOneWidget);
  });

  testWidgets('an unlinked signature is linked first, then the document', (
    tester,
  ) async {
    final repo = _Repo(
      documents: [_document('a')],
      ecp: const EcpState(enabled: true),
    );
    await _pump(tester, const SigningScreen(documentId: 'a'), repo);
    expect(find.text('Сначала привяжите ЭЦП'), findsOneWidget);

    await tester.tap(find.byKey(const Key('signing-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('signing-start')));
    await tester.pump();
    repo.nextState = SigningState.signed;
    await _poll(tester);
    await tester.pumpAndSettle();

    expect(find.text('Подписание через eGov mobile'), findsOneWidget);
    // Agreeing to link the key is not agreeing to sign the document.
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('signing-start')))
          .onPressed,
      isNull,
    );
    expect(repo.started, 1);
  });

  testWidgets('stops asking when the server is gone past the deadline', (
    tester,
  ) async {
    final repo = _Repo(documents: [_document('a')])
      ..expiresAt = DateTime.now().subtract(const Duration(minutes: 2))
      ..failState = const DocumentFailure(DocumentFailureKind.network);
    await _pump(tester, const SigningScreen(documentId: 'a'), repo);
    await tester.tap(find.byKey(const Key('signing-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('signing-start')));
    await tester.pump();
    await _poll(tester);

    expect(find.text('Время вышло, начните заново'), findsOneWidget);
    final asked = repo.stateCalls;
    await _poll(tester);
    expect(repo.stateCalls, asked);
  });

  testWidgets('keeps asking through a short network failure', (tester) async {
    final repo = _Repo(documents: [_document('a')])
      ..expiresAt = DateTime.now().add(const Duration(minutes: 5))
      ..failState = const DocumentFailure(DocumentFailureKind.network);
    await _pump(tester, const SigningScreen(documentId: 'a'), repo);
    await tester.tap(find.byKey(const Key('signing-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('signing-start')));
    await tester.pump();
    await _poll(tester);
    expect(find.text('Подтвердите в eGov mobile'), findsOneWidget);

    repo
      ..failState = null
      ..nextState = SigningState.signed;
    await _poll(tester);
    expect(find.text('Подпись получена'), findsOneWidget);
  });

  test('documents past the first page are loaded too', () async {
    final repo = _Repo(
      documents: [
        for (var i = 0; i < 45; i++) _document('$i', canSign: i == 44),
      ],
    );
    final container = ProviderContainer(
      overrides: [documentsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final overview = await container.read(documentsProvider.future);

    expect(overview.waiting.single.id, '44');
    expect(overview.others.length, 44);
  });

  testWidgets('says when signing is switched off on the server', (
    tester,
  ) async {
    final repo = _Repo(ecp: const EcpState(enabled: false));
    await _pump(tester, const SigningScreen(documentId: 'a'), repo);

    expect(find.text('Подписание сейчас выключено'), findsOneWidget);
    expect(find.byKey(const Key('signing-start')), findsNothing);
  });
}
