import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/core/config/app_config_repository.dart';
import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/maintenance_http.dart';
import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/core/security/mobile_device_info_service.dart';
import 'package:flutter_application_1/features/app_update/application/app_update_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/http.dart';

JsonReply config({
  String? update,
  String platform = 'android',
  String? clientUrl,
  String? latest,
  String? releaseUrl,
  bool withClient = true,
}) => JsonReply(
  200,
  jsonEnvelope({
    'serverTime': '2026-12-10T19:00:00Z',
    'campus': {'timeZone': 'Asia/Almaty', 'utcOffsetMinutes': 300},
    'maintenance': {'isActive': false},
    'releases': [
      {
        'platform': 'ios',
        'minVersion': '9.0.0',
        'latestVersion': '9.9.9',
        'storeUrl': 'https://apps.apple.com/example',
      },
      {
        'platform': 'android',
        'minVersion': null,
        'latestVersion': latest,
        'storeUrl': releaseUrl,
      },
    ],
    if (withClient)
      'client': {
        'platform': platform,
        'version': '1.0.0+1',
        'update': ?update,
        'storeUrl': clientUrl,
      },
  }),
);

const _play = 'https://play.google.com/store/apps/details?id=example';

class _Fixture {
  _Fixture(List<JsonReply> replies, {String? header = 'android/1.0.0+1'})
    : adapter = JsonQueueAdapter(replies) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = adapter;
    container = ProviderContainer(
      overrides: [
        appUpdateConfigRepositoryProvider.overrideWithValue(
          AppConfigRepository(
            ApiHandler(dio),
            clientHeader: () async => header,
          ),
        ),
        appUpdateClockProvider.overrideWithValue(() => now),
        appUpdateLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return launchResult;
        }),
      ],
    );
  }

  final JsonQueueAdapter adapter;
  late final ProviderContainer container;
  final opened = <Uri>[];
  bool launchResult = true;
  DateTime now = DateTime.utc(2026, 12, 10, 12);

  AppUpdateController get controller =>
      container.read(appUpdateProvider.notifier);
  AppUpdateState get state => container.read(appUpdateProvider);
  void dispose() => container.dispose();
}

_Fixture _fixture(
  List<JsonReply> replies, {
  String? header = 'android/1.0.0+1',
}) {
  final fixture = _Fixture(replies, header: header);
  addTearDown(fixture.dispose);
  return fixture;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('server advice', () {
    test('no client section and unknown values change nothing', () async {
      final f = _fixture([
        config(withClient: false),
        config(update: 'something-new'),
        config(update: 'none'),
        config(), // client without an update field
      ]);
      for (var i = 0; i < 4; i++) {
        await f.controller.check(force: true);
        expect(f.state.requirement, AppUpdateRequirement.none, reason: '$i');
        expect(f.state.isRequired, isFalse);
        expect(f.state.promptVisible, isFalse);
      }
    });

    test('required carries the store link and blocks', () async {
      final f = _fixture([config(update: 'required', clientUrl: _play)]);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      expect(f.state.storeUrl, Uri.parse(_play));
    });

    test('available reads the newest version of this platform only', () async {
      final f = _fixture([config(update: 'available', latest: '1.4.0')]);
      await f.controller.check(force: true);
      expect(f.state.requirement, AppUpdateRequirement.available);
      expect(f.state.latestVersion, '1.4.0');
      expect(f.state.promptVisible, isTrue);
    });

    test('only an https store link is kept', () async {
      for (final bad in [
        'http://play.google.com/x',
        'market://details?id=example',
        'javascript:alert(1)',
        'not a url',
        '',
      ]) {
        final f = _fixture([config(update: 'required', clientUrl: bad)]);
        await f.controller.check(force: true);
        expect(f.state.storeUrl, isNull, reason: bad);
      }
    });

    test(
      'the platform release link stands in for a missing client link',
      () async {
        final f = _fixture([config(update: 'required', releaseUrl: _play)]);
        await f.controller.check(force: true);
        expect(f.state.storeUrl, Uri.parse(_play));
      },
    );

    test('a malformed update section never breaks the config', () async {
      final f = _fixture([
        JsonReply(
          200,
          jsonEnvelope({
            'serverTime': '2026-12-10T19:00:00Z',
            'maintenance': {'isActive': false},
            'releases': 'broken',
            'client': {'update': 'required', 'storeUrl': 7, 'platform': 3},
          }),
        ),
      ]);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      expect(f.state.storeUrl, isNull);
    });

    test('maintenance parsing is unaffected by the update section', () {
      final snapshot = AppConfigSnapshot.fromData({
        'serverTime': '2026-12-10T19:00:00Z',
        'maintenance': {'isActive': true},
        'client': 'garbage',
      });
      expect(snapshot.maintenance.isActive, isTrue);
      expect(snapshot.update.requirement, AppUpdateRequirement.none);
      expect(snapshot.update.hasVerdict, isFalse);
    });

    test('only an explicit verdict counts as a verdict', () {
      AppUpdateAdvice advice(Object? client) =>
          AppUpdateAdvice.fromConfig({'client': client});
      expect(advice({'update': 'none'}).hasVerdict, isTrue);
      expect(advice({'update': 'available'}).hasVerdict, isTrue);
      expect(advice({'update': 'required'}).hasVerdict, isTrue);
      expect(advice({'update': 'something-new'}).hasVerdict, isFalse);
      expect(advice({'update': 5}).hasVerdict, isFalse);
      expect(advice({'platform': 'ios'}).hasVerdict, isFalse);
      expect(advice(null).hasVerdict, isFalse);
      expect(advice('garbage').hasVerdict, isFalse);
      expect(AppUpdateAdvice.fromConfig(const {}).hasVerdict, isFalse);
    });
  });

  group('request', () {
    test('sends X-UTS-Client when the version is known', () async {
      final f = _fixture([config(update: 'none')]);
      await f.controller.check(force: true);
      expect(f.adapter.requests.single.path, appConfigPath);
      expect(
        f.adapter.requests.single.headers[clientHeaderName],
        'android/1.0.0+1',
      );
    });

    test('omits the header when the version cannot be read', () async {
      final f = _fixture([config(withClient: false)], header: null);
      await f.controller.check(force: true);
      expect(
        f.adapter.requests.single.headers.containsKey(clientHeaderName),
        isFalse,
      );
    });

    test('the header comes from the platform device info', () async {
      final container = ProviderContainer(
        overrides: [
          mobileDeviceInfoProvider.overrideWithValue(
            _Info(
              const MobileDeviceInfo(
                clientType: 'iOS',
                deviceModel: 'iPhone',
                osVersion: 'iOS 18',
                appVersion: '1.2.3+45',
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(
        await container.read(appClientHeaderProvider.future),
        'ios/1.2.3+45',
      );
    });

    test('no header when device info fails or is empty', () async {
      for (final info in [
        _Info(null),
        _Info(
          const MobileDeviceInfo(
            clientType: '',
            deviceModel: '',
            osVersion: '',
            appVersion: '',
          ),
        ),
      ]) {
        final container = ProviderContainer(
          overrides: [mobileDeviceInfoProvider.overrideWithValue(info)],
        );
        addTearDown(container.dispose);
        expect(await container.read(appClientHeaderProvider.future), isNull);
      }
    });
  });

  group('failures and re-checks', () {
    test('a failed check never blocks a working app', () async {
      final f = _fixture([
        const JsonReply(500, {'success': false}),
      ]);
      await f.controller.check(force: true);
      expect(f.state.requirement, AppUpdateRequirement.none);
    });

    test('a failed check keeps a known required update', () async {
      final f = _fixture([
        config(update: 'required', clientUrl: _play),
        const JsonReply(500, {'success': false}),
      ]);
      await f.controller.check(force: true);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      expect(f.state.storeUrl, Uri.parse(_play));
    });

    test('the server can lift a required update', () async {
      final f = _fixture([config(update: 'required'), config(update: 'none')]);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isFalse);
    });

    test('an answer without a verdict keeps a required update', () async {
      final f = _fixture([
        config(update: 'required', clientUrl: _play),
        config(withClient: false), // the version header did not arrive
        config(update: 'something-new'), // a value this app does not know
        config(), // a client section without an update field
      ]);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      for (var i = 0; i < 3; i++) {
        await f.controller.check(force: true);
        expect(f.state.isRequired, isTrue, reason: 'answer $i');
        expect(f.state.storeUrl, Uri.parse(_play), reason: 'answer $i');
      }
      expect(f.adapter.requests, hasLength(4));
    });

    test('an answer without a verdict keeps the soft prompt', () async {
      final f = _fixture([
        config(update: 'available', latest: '9.9.9'),
        config(withClient: false),
      ]);
      await f.controller.check(force: true);
      expect(f.state.promptVisible, isTrue);
      await f.controller.check(force: true);
      expect(f.state.requirement, AppUpdateRequirement.available);
      expect(f.state.promptVisible, isTrue);
    });

    test('an explicit verdict still replaces a missing one', () async {
      final f = _fixture([
        config(update: 'required'),
        config(withClient: false),
        config(update: 'none'),
      ]);
      await f.controller.check(force: true);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isTrue);
      await f.controller.check(force: true);
      expect(f.state.isRequired, isFalse);
    });

    test('checks that follow each other closely are not repeated', () async {
      final f = _fixture([config(update: 'none'), config(update: 'required')]);
      await f.controller.check(force: true);
      await f.controller.check();
      await f.controller.check();
      expect(f.adapter.requests, hasLength(1));
      expect(f.state.isRequired, isFalse);
    });

    test(
      'returning to the app waits for the startup check and the gap',
      () async {
        final f = _fixture([
          config(update: 'none'),
          config(update: 'required'),
        ]);
        await f.controller.checkOnResume();
        expect(f.adapter.requests, isEmpty, reason: 'no startup check yet');

        await f.controller.check(force: true);
        await f.controller.checkOnResume();
        expect(f.adapter.requests, hasLength(1), reason: 'too soon');

        f.now = f.now.add(const Duration(seconds: 31));
        await f.controller.checkOnResume();
        expect(f.adapter.requests, hasLength(2));
        expect(f.state.isRequired, isTrue);
      },
    );

    test(
      'a startup check that failed is retried when the user returns',
      () async {
        final f = _fixture([
          const JsonReply(500, {'success': false}),
          config(update: 'required'),
        ]);
        await f.controller.check(force: true);
        await f.controller.checkOnResume();
        expect(f.adapter.requests, hasLength(2));
        expect(f.state.isRequired, isTrue);
      },
    );

    test('concurrent checks share one request', () async {
      final f = _fixture([config(update: 'none')]);
      await Future.wait([
        f.controller.check(force: true),
        f.controller.check(force: true),
      ]);
      expect(f.adapter.requests, hasLength(1));
    });
  });

  group('later', () {
    test('postponing hides the prompt and remembers the version', () async {
      final f = _fixture([
        config(update: 'available', latest: '1.4.0'),
        config(update: 'available', latest: '1.4.0'),
        config(update: 'available', latest: '1.5.0'),
      ]);
      await f.controller.check(force: true);
      expect(f.state.promptVisible, isTrue);

      await f.controller.postpone();
      expect(f.state.promptVisible, isFalse);
      expect(
        (await SharedPreferences.getInstance()).getString(
          appUpdateDismissedKey,
        ),
        '1.4.0',
      );

      await f.controller.check(force: true);
      expect(
        f.state.promptVisible,
        isFalse,
        reason: 'same version, still later',
      );

      await f.controller.check(force: true);
      expect(
        f.state.promptVisible,
        isTrue,
        reason: 'a newer version asks again',
      );
    });

    test('the choice survives a restart', () async {
      SharedPreferences.setMockInitialValues({appUpdateDismissedKey: '1.4.0'});
      final f = _fixture([config(update: 'available', latest: '1.4.0')]);
      await f.controller.check(force: true);
      expect(f.state.requirement, AppUpdateRequirement.available);
      expect(f.state.promptVisible, isFalse);
    });

    test('without a stated version later lasts until restart', () async {
      final f = _fixture([
        config(update: 'available'),
        config(update: 'available'),
      ]);
      await f.controller.check(force: true);
      await f.controller.postpone();
      await f.controller.check(force: true);
      expect(f.state.promptVisible, isFalse);
      expect(
        (await SharedPreferences.getInstance()).getString(
          appUpdateDismissedKey,
        ),
        isNull,
      );
    });

    test('a required update cannot be postponed', () async {
      final f = _fixture([config(update: 'required')]);
      await f.controller.check(force: true);
      await f.controller.postpone();
      expect(f.state.isRequired, isTrue);
      expect(f.state.dismissed, isFalse);
    });

    test(
      'an available update becoming required ignores an old Later',
      () async {
        SharedPreferences.setMockInitialValues({
          appUpdateDismissedKey: '1.4.0',
        });
        final f = _fixture([config(update: 'required', latest: '1.4.0')]);
        await f.controller.check(force: true);
        expect(f.state.isRequired, isTrue);
      },
    );
  });

  group('store', () {
    test('opens the link the server gave', () async {
      final f = _fixture([config(update: 'required', clientUrl: _play)]);
      await f.controller.check(force: true);
      expect(await f.controller.openStore(), isTrue);
      expect(f.opened, [Uri.parse(_play)]);
    });

    test('android falls back to its Play page', () async {
      debugDefaultTargetPlatform = TargetPlatform.android;
      final f = _fixture([config(update: 'required')]);
      await f.controller.check(force: true);
      expect(await f.controller.openStore(), isTrue);
      expect(f.opened.single.host, 'play.google.com');
      expect(f.opened.single.queryParameters['id'], 'kz.kuam.uts.mobile');
    });

    test('ios has no invented link', () async {
      debugDefaultTargetPlatform = TargetPlatform.iOS;
      final f = _fixture([
        JsonReply(
          200,
          jsonEnvelope({
            'serverTime': '2026-12-10T19:00:00Z',
            'maintenance': {'isActive': false},
            'releases': [
              {'platform': 'ios', 'latestVersion': '2.0.0', 'storeUrl': null},
            ],
            'client': {'platform': 'ios', 'update': 'required'},
          }),
        ),
      ]);
      await f.controller.check(force: true);
      expect(f.controller.storeUri, isNull);
      expect(await f.controller.openStore(), isFalse);
      expect(f.opened, isEmpty);
    });

    test('a store that does not open is reported', () async {
      final f = _fixture([config(update: 'required', clientUrl: _play)]);
      await f.controller.check(force: true);
      f.launchResult = false;
      expect(await f.controller.openStore(), isFalse);
    });
  });
}

set debugDefaultTargetPlatform(TargetPlatform platform) =>
    debugDefaultTargetPlatformOverride = platform;

class _Info implements MobileDeviceInfoService {
  _Info(this.info);
  final MobileDeviceInfo? info;

  @override
  Future<MobileDeviceInfo> read() async =>
      info ?? (throw const FormatException('unavailable'));
}
