import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_application_1/features/auth/application/user_session_cache.dart';
import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/application/signing_controller.dart';
import 'package:flutter_application_1/features/student/documents/data/document_file_store.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'documents_fixture.dart';

void main() {
  test('logout clears the documents of the previous account', () async {
    final repository = FakeDocumentsRepository()
      ..sections = {
        DocumentSection.done: [documentJson(title: 'Справка first')],
      }
      ..services = [serviceJson(title: 'Услуга first')]
      ..starts = [operation(SigningStatus.waiting)];
    final files = MemoryDocumentFiles();
    final store = MemorySigningStore();
    var account = 'first';
    final container = ProviderContainer(
      overrides: [
        documentsRepositoryProvider.overrideWithValue(repository),
        documentFilesProvider.overrideWithValue(files),
        signingSessionStoreProvider.overrideWithValue(store),
        documentsAccountProvider.overrideWithValue(() => account),
      ],
    );
    addTearDown(container.dispose);
    final done = documentSectionProvider(DocumentSection.done);
    // Экраны ещё открыты, когда меняется учётная запись.
    container.listen(done, (_, _) {});
    container.listen(documentServicesProvider, (_, _) {});
    container.listen(signingProvider, (_, _) {});

    expect(
      (await container.read(done.future)).items.single.title,
      'Справка first',
    );
    await container.read(documentServicesProvider.future);
    await container.read(signingProvider.notifier).begin(documentId: 'doc');
    await files.save(Uint8List(0), 'open.pdf');

    account = 'second';
    repository
      ..sections = {
        DocumentSection.done: [documentJson(title: 'Справка second')],
      }
      ..services = [serviceJson(title: 'Услуга second')];
    container.read(Provider<void>((ref) => invalidateUserSessionCache(ref)));

    expect(
      (await container.read(done.future)).items.single.title,
      'Справка second',
    );
    expect(
      (await container.read(documentServicesProvider.future))
          .items
          .single
          .title,
      'Услуга second',
    );
    expect(await container.read(signingProvider.future), isNull);
    expect(files.open, isEmpty);
    expect(files.cleared, 1);
  });

  group('temporary PDF', () {
    late Directory temporary;
    late DocumentFileStore files;

    setUp(() async {
      temporary = await Directory.systemTemp.createTemp('uts-documents-test');
      files = DocumentFileStore(temporaryDirectory: () async => temporary);
    });
    tearDown(() => temporary.delete(recursive: true));

    test('is removed after closing and on logout', () async {
      final path = await files.save(Uint8List.fromList([1]), 'Справка.pdf');
      expect(path, endsWith('/Справка.pdf'));
      expect(await File(path).exists(), isTrue);
      await files.discard(path);
      expect(await File(path).exists(), isFalse);

      final second = await files.save(Uint8List.fromList([1]), 'a.pdf');
      await files.clear();
      expect(await File(second).exists(), isFalse);
    });

    test('left by a closed app is swept by the next one', () async {
      final old = await files.save(Uint8List.fromList([1]), 'old.pdf');
      final next = DocumentFileStore(temporaryDirectory: () async => temporary);
      final path = await next.save(Uint8List.fromList([1]), 'new.pdf');
      expect(await File(old).exists(), isFalse);
      expect(await File(path).exists(), isTrue);
    });

    test('has a safe name', () {
      expect(DocumentFileStore.safeFileName('../a/b:c.pdf'), '.. a b c.pdf');
      expect(DocumentFileStore.safeFileName(''), 'document.pdf');
      expect(DocumentFileStore.safeFileName('..'), 'document.pdf');
      expect(DocumentFileStore.safeFileName('я' * 300).length, 64);
    });
  });
}
