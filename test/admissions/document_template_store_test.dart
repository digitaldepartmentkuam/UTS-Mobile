import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/admissions/documents/data/document_template_store.dart';
import 'package:flutter_application_1/features/admissions/documents/data/public_documents_repository.dart';

void main() {
  test(
    'equal filenames and unsafe opaque IDs cannot collide or escape cache',
    () async {
      final root = await Directory.systemTemp.createTemp('uts-template-test-');
      addTearDown(() => root.delete(recursive: true));
      final store = DocumentTemplateStore(root: root);
      final first = await store.save(
        '../first+/=',
        const DocumentTemplate([1, 2], 'Заявление.docx'),
      );
      final second = await store.save(
        '../second+/=',
        const DocumentTemplate([3, 4], 'Заявление.docx'),
      );
      expect(first.path, isNot(second.path));
      expect(await first.readAsBytes(), [1, 2]);
      expect(await second.readAsBytes(), [3, 4]);
      expect(first.uri.pathSegments.last, 'Заявление.docx');
      expect(second.uri.pathSegments.last, 'Заявление.docx');
      expect(first.parent.path, startsWith(root.path));
      expect(
        first.parent.uri.pathSegments.where((s) => s.isNotEmpty).last,
        matches(RegExp(r'^[a-f0-9]{64}$')),
      );
      for (final name in ['../escape.pdf', 'a/b.doc', 'a\\b.docx', '..']) {
        await expectLater(
          store.save('bad', DocumentTemplate([0], name)),
          throwsFormatException,
        );
      }
      final updated = await store.save(
        '../first+/=',
        const DocumentTemplate([5], 'Заявление.docx'),
      );
      expect(await updated.readAsBytes(), [5]);
      expect(await second.readAsBytes(), [3, 4]);
    },
  );
}
