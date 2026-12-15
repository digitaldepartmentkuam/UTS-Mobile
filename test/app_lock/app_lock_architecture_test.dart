import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app lock domain is platform independent and presentation has no data imports', () {
    for (final file in Directory(
      'lib/features/app_lock',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll('\\', '/');
      final source = file.readAsStringSync();
      final imports = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''')
          .allMatches(source)
          .map((match) => match[1]!);
      if (path.contains('/domain/')) {
        expect(
          imports.where(
            (uri) => uri.startsWith('package:') || uri.contains('../'),
          ),
          isEmpty,
          reason: path,
        );
      }
      if (path.contains('/presentation/')) {
        expect(
          imports.where(
            (uri) =>
                uri.contains('/data/') ||
                uri.contains('/core/network/') ||
                uri.contains('local_auth') ||
                uri.contains('secure_storage'),
          ),
          isEmpty,
          reason: path,
        );
      }
      expect(
        imports.where(
          (uri) =>
              uri.contains('shared_preferences') ||
              uri.contains('token_store') ||
              uri.contains('api_client') ||
              uri.contains('api_handler'),
        ),
        isEmpty,
        reason: 'Local protection must not become server auth: $path',
      );
    }
  });
}
