import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/content/application/public_content_providers.dart';
import 'package:flutter_application_1/features/admissions/content/data/api_public_content_repository.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';
import 'package:flutter_application_1/features/admissions/presentation/public_content_detail_screen.dart';
import 'package:flutter_application_1/features/admissions/presentation/university_carousel.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

void main() {
  test('carousel json keeps order and resolves gateway media', () {
    final first = PublicContentItem.fromJson({
      'id_Enc': 'b',
      'title': ' Позже ',
      'body': 'Текст',
      'imageUrl': '/api/admissions/public/media/photo.png',
      'sortOrder': 2,
    });
    final earlier = PublicContentItem.fromJson({
      'id_Enc': 'a',
      'title': 'Раньше',
      'body': '',
      'imageUrl': ' https://cdn.example/a.jpg ',
      'sortOrder': 0,
    });
    final items = [first, earlier]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    expect(items.map((item) => item.id), ['a', 'b']);
    expect(first.title, 'Позже');
    expect(
      const PublicContentItem(
        id: 'long',
        title: 't',
        body: 'abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz1234567890EXTRA',
        sortOrder: 0,
      ).excerpt.length,
      110,
    );
    expect(
      first.imageUri('http://172.31.144.1:5000'),
      'http://172.31.144.1:5000/api/admissions/public/media/photo.png',
    );
    expect(
      earlier.imageUri('http://172.31.144.1:5000'),
      'https://cdn.example/a.jpg',
    );
  });

  test(
    'repository requests carousel content for the current language',
    () async {
      final adapter = _QueueAdapter([
        _Spec(200, {
          'success': true,
          'status': 200,
          'message': 'OK',
          'data': {
            'items': [
              {
                'id_Enc': 'post',
                'title': 'Кампус',
                'body': 'Дымка',
                'imageUrl': '/api/admissions/public/media/a.png',
                'sortOrder': 0,
              },
            ],
          },
        }),
      ]);
      final dio = Dio(BaseOptions(baseUrl: 'http://172.31.144.1:5000'));
      dio.httpClientAdapter = adapter;

      final items = await ApiPublicContentRepository(ApiHandler(dio))
          .carousel(language: 'ru');

      expect(adapter.requests.single.path, '/api/admissions/public/content');
      expect(adapter.requests.single.queryParameters, {
        'kind': 'carousel',
        'language': 'ru',
        'pageNumber': 1,
        'pageSize': 20,
      });
      expect(items.single.title, 'Кампус');
      expect(
        items.single.imageUri('http://172.31.144.1:5000'),
        'http://172.31.144.1:5000/api/admissions/public/media/a.png',
      );
    },
  );

  testWidgets('swipe left shows the next card and swipe right returns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicContentRepositoryProvider.overrideWithValue(
            _FixedCarousel([
              const PublicContentItem(
                id: '1',
                title: 'Первая',
                body: 'Один',
                sortOrder: 0,
              ),
              const PublicContentItem(
                id: '2',
                title: 'Вторая',
                body: 'Два',
                sortOrder: 1,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: UniversityCarousel()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('carousel-front-1')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('carousel-front-1')),
      const Offset(-240, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('carousel-front-2')), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('carousel-front-2')),
      const Offset(240, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('carousel-front-1')), findsOneWidget);
  });

  testWidgets('tap opens the full post', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const body =
        'Polnyy tekst zapisi, kotoryy ne obrezaetsya na ekrane detali.';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicContentRepositoryProvider.overrideWithValue(
            _FixedCarousel(const [
              PublicContentItem(
                id: '1',
                title: 'Zaglavie',
                body: body,
                sortOrder: 0,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: UniversityCarousel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('carousel-front-1')));
    await tester.pumpAndSettle();
    expect(find.byType(PublicContentDetailScreen), findsOneWidget);
    expect(find.text(body), findsOneWidget);
  });
}

class _FixedCarousel implements PublicContentRepository {
  _FixedCarousel(this.items);
  final List<PublicContentItem> items;

  @override
  Future<List<PublicContentItem>> carousel({required String language}) async =>
      items;
}

class _Spec {
  const _Spec(this.status, this.body);
  final int status;
  final Object? body;
}

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.specs);
  final List<_Spec> specs;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final spec = specs.removeAt(0);
    return ResponseBody.fromString(
      jsonEncode(spec.body),
      spec.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
