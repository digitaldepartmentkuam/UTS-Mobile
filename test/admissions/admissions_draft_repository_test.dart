import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/network/token_store.dart';
import 'package:flutter_application_1/features/admissions/application/data/secure_admissions_draft_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';

import 'draft_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({
      'uts.mobile.tokens.v2': 'auth-record-sentinel',
    }),
  );
  test(
    'cold start restores program and consent without restoring the card',
    () async {
      final staging = SecureAdmissionsDraftRepository(
        baseUrl: 'https://staging.example.test',
      );
      await staging.write(
        AdmissionsDraft(
          card: completePersonalCard(),
          program: const DraftProgram(
            id: 'program',
            courseId: 'course',
            yearId: 'year',
            name: 'Program',
            code: 'P',
          ),
          contractReviewed: true,
        ),
      );
      final reopened = SecureAdmissionsDraftRepository(
        baseUrl: 'https://staging.example.test/',
      );
      final restored = await reopened.read();
      expect(restored.card.values, isEmpty);
      expect(restored.program?.id, 'program');
      expect(restored.contractReviewed, isTrue);
      final records = await const FlutterSecureStorage().readAll();
      expect(
        jsonDecode(records.values.singleWhere((s) => s.startsWith('{'))),
        isNot(contains('card')),
      );
      final other = SecureAdmissionsDraftRepository(
        baseUrl: 'https://other.example.test',
      );
      expect((await other.read()).card.completedCount, 0);
      expect(
        await const FlutterSecureStorage().read(key: 'uts.mobile.tokens.v2'),
        'auth-record-sentinel',
      );
      await reopened.clear();
      expect((await staging.read()).card.completedCount, 0);
      expect(
        await const FlutterSecureStorage().read(key: 'uts.mobile.tokens.v2'),
        'auth-record-sentinel',
      );
    },
  );
  test('queued clear follows pending saves, leaving no stale draft', () async {
    final repo = SecureAdmissionsDraftRepository(
      baseUrl: 'https://example.test',
    );
    await Future.wait([
      repo.write(AdmissionsDraft(card: completePersonalCard())),
      repo.write(
        AdmissionsDraft(
          card: completePersonalCard(
            changes: {PersonalCardField.firstName: 'Новое'},
          ),
        ),
      ),
      repo.clear(),
    ]);
    expect((await repo.read()).card.completedCount, 0);
  });
  test(
    'corrupted local data is reported without erasing the stored record',
    () async {
      final repo = SecureAdmissionsDraftRepository(
        baseUrl: 'https://example.test',
      );
      await repo.write(AdmissionsDraft());
      final storage = const FlutterSecureStorage();
      final records = await storage.readAll();
      final key = records.keys.singleWhere(
        (key) => key.startsWith('uts.admissions.draft.v1.'),
      );
      const broken = '{"version":2,"pending":"broken"}';
      await storage.write(key: key, value: broken);
      await expectLater(repo.read(), throwsFormatException);
      expect(await storage.read(key: key), broken);
    },
  );

  for (final version in [1, 2, 3]) {
    test(
      'migrates version $version, including partial records, idempotently',
      () async {
        final repo = SecureAdmissionsDraftRepository(
          baseUrl: 'https://example.test',
        );
        const storage = FlutterSecureStorage();
        await repo.write(AdmissionsDraft());
        final key = (await storage.readAll()).keys.singleWhere(
          (key) => key.startsWith('uts.admissions.draft.v1.'),
        );
        final pending = {
          'requestId': 'original-request-id',
          'secretCode': 'pending-secret',
          'card': {
            'values': {'iin': 'pending-iin'},
          },
        };
        final activated = {
          'secret': 'status-secret',
          'applicationToken': 'used-token',
          'activatedLogin': 'previous-login',
          'data': {
            'application': {
              'number': 'first',
              'status': 'accepted',
              'phone': 'history-phone',
            },
            'card': {
              'values': {'iin': 'history-iin'},
            },
          },
        };
        await storage.write(
          key: key,
          value: jsonEncode({
            'version': version,
            'card': {
              'values': {'iin': 'editable-iin'},
            },
            'pending': pending,
            'program': {'id': 'partial'},
            'history': [
              activated,
              {'data': null},
              {
                'secret': 'second-secret',
                'applicationToken': 'unused-token',
                'data': {
                  'application': {'number': 'second'},
                },
              },
            ],
          }),
        );
        final restored = await repo.read();
        expect(restored.card.values, isEmpty);
        expect(restored.history.map((entry) => entry.number), [
          'first',
          'second',
        ]);
        expect(restored.history.first.isActivated, isTrue);
        expect(restored.history.first.applicationToken, isNull);
        expect(restored.history.last.applicationToken, 'unused-token');
        expect(restored.pending, pending);
        final migrated = (await storage.read(key: key))!;
        expect(jsonDecode(migrated)['version'], 3);
        expect(jsonDecode(migrated)['pending'], pending);
        for (final value in [
          'editable-iin',
          'history-iin',
          'history-phone',
          'previous-login',
          '"used-token"',
        ]) {
          // An unused token in the second entry must survive migration.
          expect(migrated, isNot(contains(value)));
        }
        await repo.read();
        expect(await storage.read(key: key), migrated);
      },
    );
  }

  test('student sign-out keeps the application number and secret', () async {
    SharedPreferences.setMockInitialValues({});
    SecureTokenStore.debugResetProcessBarrier();
    const secret = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ';
    final drafts = SecureAdmissionsDraftRepository(
      baseUrl: 'https://example.test',
    );
    await drafts.write(
      AdmissionsDraft(
        history: [
          ServerApplication(
            secret,
            {
              'application': {
                'id_Enc': 'id',
                'number': 'APP-2026-000001',
                'programmeName': 'Программа',
                'academicYearID_Enc': 'year',
                'status': 'submitted',
                'submittedAt': '2026-12-08T10:00:00Z',
                'updatedAt': '2026-12-08T10:00:00Z',
              },
              'card': completePersonalCard().toJson(),
              'contractReviewed': true,
            },
            applicationToken: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ',
            expiresAt: DateTime.utc(2027, 8),
          ),
        ],
      ),
    );
    final tokens = SecureTokenStore();
    await tokens.writeRecord(
      const TokenRecord(
        refreshToken: 'refresh-token',
        accessToken: 'access-token',
      ),
    );
    await tokens.clearRefreshToken();
    final restored = await drafts.read();
    expect(restored.history.single.number, 'APP-2026-000001');
    expect(restored.history.single.secret, secret);
    expect(restored.history.single.status, 'submitted');
    expect(
      restored.history.single.applicationToken,
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ',
    );
    expect(restored.history.single.expiresAt, DateTime.utc(2027, 8));
    expect(await tokens.readRecord(), isNull);
    SecureTokenStore.debugResetProcessBarrier();
  });
}
