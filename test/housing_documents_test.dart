import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_housing_documents_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_student_housing_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/student_dormitory_screen.dart';

import 'helpers/localized_app.dart';

final _place = {
  'buildingName': 'Корпус №1',
  'floorNumber': 3,
  'category': 'Men',
  'roomNumber': '12',
  'bedNumber': 2,
};

Map<String, Object?> _documents([Map<String, Object?> more = const {}]) => {
  'identity': 'missing',
  'benefits': 0,
  'benefitsWithPaper': 0,
  'benefitsConfirmed': 0,
  'medical': false,
  'medicalAccepted': false,
  'receipt': false,
  'receiptAccepted': false,
  ...more,
};

MyHousing _my(Map<String, Object?>? documents) => decodeMyHousing({
  'categories': ['Men'],
  'wish': {
    'place': _place,
    'chosenAtUtc': '2026-12-14T09:00:00Z',
    'application': {'state': 'missing', 'documents': documents},
  },
});

class _Housing implements StudentHousingRepository {
  _Housing(this.my);
  MyHousing my;
  int prepared = 0;

  @override
  Future<MyHousing> load() async => my;
  @override
  Future<List<BuildingRoomOptions>> rooms() async => const [];
  @override
  Future<MyHousing> preparePaper() async {
    prepared++;
    return my;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Card implements HousingDocumentsRepository {
  _Card({this.failure, this.onUpload});
  final HousingUploadFailure? failure;
  final void Function()? onUpload;
  final sent = <(HousingFileSlot, String?)>[];

  @override
  Future<List<HousingBenefit>> benefits() async => const [
    HousingBenefit(code: 'orphan', nameRu: 'Сирота'),
  ];

  @override
  Future<void> upload(
    HousingFileSlot slot,
    HousingFile file, {
    String? benefitCode,
  }) async {
    if (failure != null) throw failure!;
    sent.add((slot, benefitCode));
    onUpload?.call();
  }
}

class _Picker implements HousingFilePicker {
  final asked = <HousingFileSource>[];
  @override
  Future<HousingFile?> pick(HousingFileSource source) async {
    asked.add(source);
    return HousingFile(bytes: Uint8List(1), name: 'a.jpg');
  }
}

final _picker = _Picker();

Future<void> _pump(WidgetTester tester, _Housing housing, _Card card) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      studentHousingRepositoryProvider.overrideWithValue(housing),
      housingDocumentsRepositoryProvider.overrideWithValue(card),
      housingFilePickerProvider.overrideWithValue(_picker),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    localizedTestApp(
      container: container,
      locale: const Locale('ru'),
      home: const StudentDormitoryScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// The server: remembers what it was asked and answers from [replies] by «METHOD path».
class _Server implements HttpClientAdapter {
  _Server(this.replies);
  final Map<String, (int, Object?)> replies;
  final asked = <String>[];
  FormData? form;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.path}';
    asked.add(key);
    if (options.data is FormData) form = options.data as FormData;
    await requestStream?.drain<void>();
    final (status, body) = replies[key]!;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiHousingDocumentsRepository _api(_Server server) =>
    ApiHousingDocumentsRepository(
      ApiHandler(
        Dio(BaseOptions(baseUrl: 'https://test.local'))
          ..httpClientAdapter = server,
      ),
    );

HousingFile _file(List<int> bytes) =>
    HousingFile(bytes: Uint8List.fromList(bytes), name: 'scan');
final _pdf = _file(utf8.encode('%PDF-1.7'));

Matcher _fails(HousingUploadFailureKind kind) =>
    throwsA(isA<HousingUploadFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  test('what the server says about the documents', () {
    HousingDocuments of(Map<String, Object?> more) =>
        _my(_documents(more)).wish!.paper.documents!;
    expect(_my(null).wish!.paper.documents, isNull);
    expect(of({}).readyToApply, isFalse);
    expect(of({}).benefit, isNull);
    final some = of({
      'identity': 'checked',
      'benefits': 2,
      'benefitsWithPaper': 1,
      'medical': true,
      'receiptAccepted': true,
    });
    expect(some.readyToApply, isTrue);
    expect(some.benefit, HousingDocumentState.uploaded);
    expect(some.medical, HousingDocumentState.uploaded);
    expect(some.receipt, HousingDocumentState.checked);
    expect(
      housingFailureFor(422, 'identity_required'),
      HousingFailureKind.identityRequired,
    );
  });

  group('files go to the card', () {
    test('a file with its slot', () async {
      final server = _Server({
        'POST /api/auth/card/files': (200, {'success': true, 'data': {}}),
      });
      await _api(server).upload(HousingFileSlot.medical075, _pdf);
      expect(server.form!.fields.single.value, 'Medical075');
      expect(
        server.form!.files.single.value.contentType.toString(),
        'application/pdf',
      );
    });

    test('the receipt goes to the dormitory, not to the card', () async {
      const path = 'POST /api/dormitories-api/my/receipt';
      final server = _Server({
        path: (200, {'success': true}),
      });
      await _api(server).upload(HousingFileSlot.receipt, _pdf);
      expect(server.asked, [path]);
      expect(server.form!.fields, isEmpty);
      server.replies[path] = (
        409,
        {
          'success': false,
          'details': {'code': 'receipt_accepted'},
        },
      );
      await expectLater(
        _api(server).upload(HousingFileSlot.receipt, _pdf),
        _fails(HousingUploadFailureKind.locked),
      );
    });

    test('a benefit is stated once and its paper names it', () async {
      Map<String, Object?> card(List<Object?> items) => {
        'success': true,
        'data': {
          'benefits': {'items': items},
        },
      };
      final stated = {'benefitID_Enc': 'enc-7', 'kind': 'orphan'};
      final server = _Server({
        'GET /api/auth/card': (200, card([])),
        'POST /api/auth/card/benefits': (200, card([stated])),
        'POST /api/auth/card/files': (200, card([stated])),
      });
      await _api(server)
          .upload(HousingFileSlot.benefit, _pdf, benefitCode: 'orphan');
      expect(server.asked, hasLength(3));
      expect(
        server.form!.fields.map((f) => '${f.key}=${f.value}'),
        contains('benefitId=enc-7'),
      );

      server.replies['GET /api/auth/card'] = (200, card([stated]));
      server.asked.clear();
      await _api(server)
          .upload(HousingFileSlot.benefit, _pdf, benefitCode: 'orphan');
      expect(server.asked, isNot(contains('POST /api/auth/card/benefits')));
    });

    test('refusals', () async {
      final server = _Server({});
      final api = _api(server);
      await expectLater(
        api.upload(HousingFileSlot.identity, _file([1, 2, 3, 4, 5])),
        _fails(HousingUploadFailureKind.wrongType),
      );
      await expectLater(
        api.upload(
          HousingFileSlot.identity,
          _file(Uint8List(ApiHousingDocumentsRepository.maxBytes + 1)),
        ),
        _fails(HousingUploadFailureKind.tooLarge),
      );
      expect(server.asked, isEmpty);
      for (final (status, details, kind) in [
        (
          400,
          {'code': 'card_file_invalid', 'reason': 'count'},
          HousingUploadFailureKind.tooMany,
        ),
        (409, {'code': 'card_locked'}, HousingUploadFailureKind.locked),
        (429, null, HousingUploadFailureKind.tooOften),
        (500, null, HousingUploadFailureKind.unavailable),
      ]) {
        server.replies['POST /api/auth/card/files'] = (
          status,
          {'success': false, 'details': details},
        );
        await expectLater(
          api.upload(HousingFileSlot.identity, _pdf),
          _fails(kind),
        );
      }
    });
  });

  testWidgets('identity first, then the application', (tester) async {
    final housing = _Housing(_my(_documents()));
    final card = _Card(
      onUpload: () => housing.my = _my(_documents({'identity': 'uploaded'})),
    );
    await _pump(tester, housing, card);
    // The one button asks for what is missing.
    expect(find.byKey(const Key('housing-prepare')), findsNothing);
    expect(find.text('0 из 3'), findsOne);
    expect(find.text('Удостоверение личности'), findsNothing);

    await _tap(tester, 'housing-add-identity');
    expect(find.text('PDF, JPG или PNG до 10 МБ'), findsOne);
    await _tap(tester, 'housing-option-0');
    expect(_picker.asked.last, HousingFileSource.camera);
    expect(card.sent, [(HousingFileSlot.identity, null)]);
    expect(find.text('1 из 3'), findsOne);
    await _tap(tester, 'housing-documents-toggle');
    expect(find.text('На проверке'), findsOne);
    // No social status: said to be optional, and it stands in the way of nothing.
    expect(find.text('Необязательно, только если есть'), findsOne);
    await _tap(tester, 'housing-prepare');
    expect(housing.prepared, 1);
  });

  testWidgets('the certificate and the benefit are chosen from a list', (
    tester,
  ) async {
    final card = _Card();
    await _pump(tester, _Housing(_my(_documents())), card);
    await _tap(tester, 'housing-documents-toggle');
    await _tap(tester, 'housing-upload-medical');
    await _tap(tester, 'housing-option-2');
    await _tap(tester, 'housing-option-2');
    await _tap(tester, 'housing-upload-benefit');
    expect(find.text('Сирота'), findsOne);
    await _tap(tester, 'housing-option-0');
    await _tap(tester, 'housing-option-1');
    expect(card.sent, [
      (HousingFileSlot.fluorography, null),
      (HousingFileSlot.benefit, 'orphan'),
    ]);
  });

  testWidgets('a checked document cannot be changed, a refusal is explained', (
    tester,
  ) async {
    final card = _Card(
      failure: const HousingUploadFailure(HousingUploadFailureKind.tooLarge),
    );
    final my = _my(_documents({'identity': 'checked'}));
    await _pump(tester, _Housing(my), card);
    await _tap(tester, 'housing-documents-toggle');
    expect(find.byKey(const Key('housing-upload-identity')), findsNothing);
    await _tap(tester, 'housing-upload-receipt');
    await _tap(tester, 'housing-option-2');
    expect(find.text('Файл больше 10 МБ. Выберите файл меньше.'), findsOne);
  });

  testWidgets('a server that asks for no documents shows none', (tester) async {
    await _pump(tester, _Housing(_my(null)), _Card());
    expect(find.byKey(const Key('housing-documents')), findsNothing);
    expect(find.byKey(const Key('housing-prepare')), findsOne);
  });
}
