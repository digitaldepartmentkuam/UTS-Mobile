import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';

import 'public_documents_test.dart' show Adapter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/admissions/documents/data/applicant_contract.dart';
import 'package:flutter_application_1/features/admissions/documents/presentation/applicant_contract_preview.dart';

import '../helpers/localized_app.dart';

void main() {
  final json = {
    'id_Enc': 'a+/=',
    'fileName': 'Contract.pdf',
    'contentType': 'application/pdf',
    'sizeBytes': 586,
    'uploadedAt': '2026-12-17T09:32:05Z',
  };
  test('decodes null and the full contract metadata', () {
    expect(ApplicantContract.decode(null), isNull);
    final info = ApplicantContract.decode(json)!;
    expect(info.id, 'a+/=');
    expect(info.fileName, 'Contract.pdf');
    expect(info.sizeBytes, 586);
    expect(info.uploadedAt, DateTime.utc(2026, 12, 17, 9, 32, 5));
  });
  test('requests public contract metadata', () async {
    final adapter = Adapter()
      ..bytes = utf8.encode(jsonEncode({'success': true, 'data': json}));
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    expect(
      (await ApplicantContractRepository(ApiHandler(dio)).metadata())?.id,
      'a+/=',
    );
    expect(adapter.request?.path, '/api/admissions/public/contract');
    expect(
      adapter.request?.extra[sessionPolicyExtraKey],
      SessionRequestPolicy.public,
    );
  });
  test('downloads PDF bytes and handles a binary JSON 404', () async {
    final adapter = Adapter()
      ..type = 'application/pdf'
      ..bytes = ascii.encode('%PDF-1.4');
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    final repo = ApplicantContractRepository(ApiHandler(dio));
    final info = ApplicantContract.decode({
      ...json,
      'sizeBytes': adapter.bytes.length,
    })!;
    expect(await repo.download(info, CancelToken(), (_, _) {}), adapter.bytes);
    expect(adapter.request?.path, '/api/admissions/public/contract/file');
    expect(
      adapter.request?.extra[sessionPolicyExtraKey],
      SessionRequestPolicy.public,
    );
    expect(adapter.request?.responseType, ResponseType.bytes);
    adapter
      ..status = 404
      ..type = 'application/json'
      ..bytes = utf8.encode('{"details":{"code":"not_found"}}');
    await expectLater(
      repo.download(info, CancelToken(), (_, _) {}),
      throwsA(isA<ContractNotPublished>()),
    );
  });
  testWidgets(
    'inline preview retries metadata and reports an unpublished contract',
    (tester) async {
      var attempts = 0;
      var ready = false;
      final container = ProviderContainer(
        overrides: [
          applicantContractProvider.overrideWith((_) async {
            if (++attempts == 1) throw StateError('Unavailable');
            return null;
          }),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        localizedTestApp(
          container: container,
          locale: const Locale('ru'),
          home: Scaffold(
            body: ApplicantContractPreview(onReady: () => ready = true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(
        find.text('Договор пока не опубликован приёмной комиссией'),
        findsOneWidget,
      );
      expect(ready, isFalse);
    },
  );
}
