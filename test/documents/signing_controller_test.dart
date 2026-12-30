import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/application/signing_controller.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_failure.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'documents_fixture.dart';

void main() {
  late FakeDocumentsRepository repository;
  late MemorySigningStore store;

  setUp(() {
    repository = FakeDocumentsRepository()
      ..starts = [operation(SigningStatus.waiting, mobileLink: 'egov://1')]
      ..polls = [operation(SigningStatus.waiting)];
    store = MemorySigningStore();
  });

  /// Новый контейнер — это приложение, запущенное заново.
  ProviderContainer launch({String account = 'student'}) {
    final container = ProviderContainer(
      overrides: [
        documentsRepositoryProvider.overrideWithValue(repository),
        signingSessionStoreProvider.overrideWithValue(store),
        documentsAccountProvider.overrideWithValue(() => account),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  int starts() => repository.calls.where((c) => c.startsWith('start')).length;

  test(
    'signing continues after the app is closed, without a second start',
    () async {
      await launch()
          .read(signingProvider.notifier)
          .begin(documentId: 'doc', title: 'Заявление');

      final next = launch();
      final session = await next.read(signingProvider.future);
      expect(session!.documentId, 'doc');
      expect(session.title, 'Заявление');
      expect(session.operation.id, 'operation-1');
      expect(session.operation.mobileLink, 'egov://1');

      await next.read(signingProvider.notifier).begin(documentId: 'doc');
      expect(starts(), 1);

      repository.polls = [operation(SigningStatus.signed)];
      final result = await next.read(signingProvider.notifier).poll();
      expect(result!.status, SigningStatus.signed);
      expect(next.read(signingProvider).value, isNull);
      expect(store.saved, isEmpty);
    },
  );

  test('signed while the app was closed: nothing is started again', () async {
    await launch().read(signingProvider.notifier).begin(documentId: 'doc');
    repository.polls = [operation(SigningStatus.signed)];
    final result = await launch()
        .read(signingProvider.notifier)
        .begin(documentId: 'doc');
    expect(result.status, SigningStatus.signed);
    expect(starts(), 1);
  });

  test('a second document waits for the first', () async {
    final container = launch();
    final signing = container.read(signingProvider.notifier);
    await signing.begin(documentId: 'doc');
    await expectLater(
      signing.begin(documentId: 'other'),
      throwsA(isA<SigningBusy>()),
    );
    expect(starts(), 1);

    // Первая истекла: вторую начать можно.
    repository.polls = [operation(SigningStatus.expired)];
    await signing.begin(documentId: 'other');
    expect(starts(), 2);
  });

  test('without the state of the first the second is not started', () async {
    final signing = launch().read(signingProvider.notifier);
    await signing.begin(documentId: 'doc');
    repository.polls = [const DocumentsFailure(DocumentsFailureKind.network)];
    await expectLater(
      signing.begin(documentId: 'other'),
      throwsA(isA<DocumentsFailure>()),
    );
    expect(starts(), 1);
    expect(store.saved, isNotEmpty);
  });

  test('an operation the server forgot is over', () async {
    final signing = launch().read(signingProvider.notifier);
    await signing.begin(documentId: 'doc');
    repository.polls = [
      const DocumentsFailure(DocumentsFailureKind.operationNotFound),
    ];
    expect((await signing.poll())!.status, SigningStatus.expired);
    expect(store.saved, isEmpty);
    expect(await signing.poll(), isNull);
  });

  test('two taps start one operation', () async {
    final signing = launch().read(signingProvider.notifier);
    await Future.wait([
      signing.begin(documentId: 'doc'),
      signing.begin(documentId: 'doc'),
    ]);
    expect(starts(), 1);
  });

  test('another account does not see the operation', () async {
    await launch().read(signingProvider.notifier).begin(documentId: 'doc');
    expect(await launch(account: 'other').read(signingProvider.future), isNull);
    expect(await launch().read(signingProvider.future), isNotNull);
  });
}
