import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/documents/data/public_documents_repository.dart';

class Adapter implements HttpClientAdapter {
  String type = 'application/json';
  int status = 200;
  List<int> bytes = utf8.encode('{"success":true,"data":{"educationLevel":"bachelor","items":[]}}');
  RequestOptions? request;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream, Future<void>? cancel) async {
    request = options;
    return ResponseBody.fromBytes(bytes, status, headers: {
      'content-type': [type],
      'content-disposition': ["attachment; filename*=UTF-8''test%20file.docx"],
    });
  }
  @override
  void close({bool force = false}) {}
}
void main() {
  test('local gateway documents', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:5000'));
    addTearDown(() => dio.close(force: true));
    final repository = PublicDocumentsRepository(ApiHandler(dio));
    for (final level in ['bachelor', 'master', 'doctoral']) {
      expect(await repository.list(level), isA<List<PublicDocument>>());
    }
  }, skip: !const bool.fromEnvironment('LIVE_DOCUMENTS'));
  test('empty list is valid and level is mandatory', () async {
    final adapter = Adapter();
    final repo = PublicDocumentsRepository(ApiHandler(Dio()..httpClientAdapter = adapter));
    expect(await repo.list('bachelor'), isEmpty);
    expect(adapter.request!.queryParameters, {'educationLevel': 'bachelor'});
    await expectLater(repo.list('unknown'), throwsA(isA<DocumentsFailure>()));
  });
  for (final type in ['application/pdf', 'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document']) {
    test('binary $type and opaque id query', () async {
      final adapter = Adapter()..type = type..bytes = [1, 2, 3];
      final repo = PublicDocumentsRepository(ApiHandler(Dio()..httpClientAdapter = adapter));
      final doc = PublicDocument({'id_Enc':'a+/=', 'name':'Name', 'isRequired':true,
        'quantity':1, 'submissionForm':'original', 'hasTemplate':true});
      final result = await repo.template(doc);
      expect(result.bytes, [1, 2, 3]);
      expect(result.name, startsWith('test file'));
      expect(adapter.request!.queryParameters, {'idEnc':'a+/='});
    });
  }
  test('binary JSON refusal preserves code', () async {
    final adapter = Adapter()..status = 403
      ..bytes = utf8.encode('{"success":false,"details":{"code":"not_for_app"}}');
    final repo = PublicDocumentsRepository(ApiHandler(Dio()..httpClientAdapter = adapter));
    final doc = PublicDocument({'id_Enc':'id', 'name':'Name', 'isRequired':true,
      'quantity':1, 'submissionForm':'copy', 'hasTemplate':true});
    await expectLater(repo.template(doc), throwsA(isA<DocumentsFailure>()
      .having((e) => e.code, 'code', 'not_for_app')));
  });
}
