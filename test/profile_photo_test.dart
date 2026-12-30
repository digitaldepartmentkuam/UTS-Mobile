import 'package:flutter_application_1/features/student/attendance/data/attendance_dto.dart';
import 'package:flutter_application_1/features/student/schedule/data/schedule_dto.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_checkin_repository.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_reference_repository.dart';

import 'helpers/http.dart';

import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/auth_user.dart';
import 'package:flutter_application_1/features/auth/domain/mobile_session.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_summary_repository.dart';
import 'package:flutter_application_1/features/student/attendance/application/attendance_summary_provider.dart';
import 'package:flutter_application_1/features/student/profile/application/profile_photo_controller.dart';
import 'package:flutter_application_1/features/student/profile/data/api_profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo.dart';
import 'package:flutter_application_1/features/student/profile/domain/profile_photo_repository.dart';
import 'package:flutter_application_1/features/student/profile/presentation/student_profile_screen.dart';
import 'package:flutter_application_1/features/student/schedule/application/schedule_controller.dart';
import 'package:flutter_application_1/features/student/attendance/domain/attendance_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_models.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_references.dart';
import 'package:flutter_application_1/features/student/schedule/domain/schedule_repository.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

class _AuthRepo implements AuthRepository {
  _AuthRepo(this.user);

  AuthUser user;
  int meCalls = 0;

  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<AuthUser> getCurrentUser() async {
    meCalls++;
    return user;
  }

  @override
  Future<AuthUser?> restoreSession() async => getCurrentUser();

  @override
  Future<AuthUser> login(String username, String password) async => user;

  @override
  Future<void> logout() async {}

  @override
  Future<void> updateProfile(AuthProfileUpdate update) async {}
  @override
  Future<List<MobileSession>> getMobileSessions() async => const [];
  @override
  Future<void> revokeMobileSession(String sessionIdEnc) async {}
  @override
  Future<void> logoutAll(String currentPassword) async {}
  @override
  Future<void> logoutOthers(String currentPassword) async {}
}

class _PhotoRepo implements ProfilePhotoRepository {
  int getCalls = 0;
  int uploadCalls = 0;
  int deleteCalls = 0;
  ProfilePhotoFailure? uploadFailure;
  Completer<void>? pending;

  @override
  Future<void> delete() async {
    deleteCalls++;
    await pending?.future;
  }

  @override
  Future<Uint8List> getPhoto(String fileName) async {
    getCalls++;
    return Uint8List.fromList(const []);
  }

  @override
  Future<ProfilePhotoRequirement> getState() async =>
      const ProfilePhotoRequirement(replacementRequired: false);

  @override
  Future<void> upload(ProfilePhotoFile file) async {
    uploadCalls++;
    await pending?.future;
    if (uploadFailure case final failure?) throw failure;
  }
}

class _Picker implements ProfileImagePicker {
  @override
  Future<ProfilePhotoFile?> pick(ProfileImageSource source) async =>
      ProfilePhotoFile(
        bytes: Uint8List.fromList([0xff, 0xd8, 0xff]),
        fileName: 'avatar.jpg',
        mimeType: 'image/jpeg',
      );
}

class _ScheduleRepo
    implements
        ScheduleRepository,
        ScheduleReferenceRepository,
        AttendanceCheckinRepository {
  @override
  Future<StudentProfile> getStudent() async => const StudentProfile(
    idEnc: 'student',
    fullName: 'Test Student',
    groupIdEnc: 'group',
    groupName: 'Group',
    subgroupIdsEnc: {},
  );

  @override
  Future<List<AcademicTerm>> getTerms() async => [
    AcademicTerm(
      idEnc: 'term',
      name: 'Term',
      startDate: DateTime(2026, 9),
      endDate: DateTime(2026, 12, 31),
      weeksCount: 18,
      isActive: true,
    ),
  ];

  @override
  Future<TimetableGrid> getGrid({
    required String termIdEnc,
    required String groupIdEnc,
    required int week,
  }) async => TimetableGridDto.fromJson({
    'weekNo': week,
    'dates': ['2026-10-26'],
    'sessions': const [],
  });

  @override
  Future<Map<String, String>> getGroups() async => {};
  @override
  Future<Map<String, String>> getRooms() async => {};
  @override
  Future<Map<String, String>> getTeachers() async => {};
  @override
  Future<SubjectReferencePage> getSubjectsPage({
    required int pageNumber,
    int pageSize = 2000,
  }) async => SubjectReferencePage(
    items: const {},
    pageNumber: pageNumber,
    pageSize: pageSize,
    totalCount: 0,
  );
  @override
  Future<MyAttendanceStatus> getAttendanceStatus(String sessionIdEnc) =>
      throw UnimplementedError();
  @override
  Future<CheckinResult> checkinWithPin({
    required String sessionIdEnc,
    required String code,
  }) => throw UnimplementedError();
  @override
  Future<CheckinResult> checkinWithQr({
    required String sessionIdEnc,
    required String token,
  }) => throw UnimplementedError();
}

class _SummaryRepo implements AttendanceSummaryRepository {
  @override
  Future<MyAttendanceSummary> getMySummary(String termIdEnc) async =>
      MyAttendanceSummaryDto.fromJson({
        'termID_Enc': termIdEnc,
        'subjects': const [],
        'absences': const [],
      });
}

final _file = ProfilePhotoFile(
  bytes: Uint8List.fromList([0xff, 0xd8, 0xff]),
  fileName: 'avatar.jpg',
  mimeType: 'image/jpeg',
);

void main() {
  for (final deleting in [false, true]) {
    test(
      'late photo mutation cannot update a replaced session (delete=$deleting)',
      () async {
        final auth = _AuthRepo(const AuthUser(userType: 'STUDENT'));
        final photos = _PhotoRepo()..pending = Completer<void>();
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            profilePhotoRepositoryProvider.overrideWithValue(photos),
          ],
        );
        addTearDown(container.dispose);
        final controller = container.read(
          profilePhotoControllerProvider.notifier,
        );
        final refreshUser = container
            .read(authStateProvider.notifier)
            .refreshCurrentUser;
        final operation = deleting
            ? controller.delete(
                previousPhotoUrl: null,
                refreshUser: refreshUser,
              )
            : controller.upload(
                _file,
                previousPhotoUrl: null,
                refreshUser: refreshUser,
              );
        expect(container.read(profilePhotoControllerProvider).isBusy, true);
        container.invalidate(profilePhotoControllerProvider);
        expect(container.read(profilePhotoControllerProvider).isBusy, false);
        photos.pending!.complete();
        expect(await operation, false);
        expect(auth.meCalls, 0);
        expect(container.read(profilePhotoControllerProvider).failure, isNull);
      },
    );
  }
  for (final body in <Object>[
    {},
    {'data': null},
    {'data': {}},
    {'data': []},
    {
      'data': {'photoChangeRequested': 'false'},
    },
    {
      'data': {'replacementRequired': false, 'reason': 5},
    },
    {
      'success': false,
      'data': {'replacementRequired': false},
    },
  ]) {
    test(
      'photo state rejects unknown or malformed data ${jsonEncode(body)}',
      () async {
        final adapter = _Adapter((_) async => jsonResponse(200, body));
        await expectLater(
          ApiProfilePhotoRepository(_dio(adapter)).getState(),
          throwsA(isA<ProfilePhotoFailure>()),
        );
      },
    );
  }
  test('explicit negative photo state remains valid', () async {
    final adapter = _Adapter(
      (_) async => jsonResponse(200, {
        'data': {'photoChangeRequested': false},
      }),
    );
    expect(
      (await ApiProfilePhotoRepository(
        _dio(adapter),
      ).getState()).replacementRequired,
      isFalse,
    );
  });

  test('extracts only safe image file names from relative photoUrl', () {
    expect(
      profilePhotoFileName('/uploads/profile/student.webp'),
      'student.webp',
    );
    expect(profilePhotoFileName('photos/avatar.jpeg'), 'avatar.jpeg');
    expect(profilePhotoFileName('https://evil.test/avatar.jpg'), isNull);
    expect(profilePhotoFileName('//evil.test/avatar.jpg'), isNull);
    expect(profilePhotoFileName('/photo/avatar.svg'), isNull);
  });

  test('downloads protected image bytes from the confirmed endpoint', () async {
    final adapter = _Adapter(
      (options) async => ResponseBody.fromBytes([1, 2, 3], 200),
    );
    final bytes = await ApiProfilePhotoRepository(_dio(adapter))
        .getPhoto('avatar.jpg');
    expect(bytes, [1, 2, 3]);
    expect(adapter.requests.single.path, '/api/profile/photo/avatar.jpg');
    expect(adapter.requests.single.responseType, ResponseType.bytes);
  });

  test(
    'uploads multipart field file with per-request 60 second timeouts',
    () async {
      final adapter = _Adapter(
        (options) async => jsonResponse(200, {'success': true}),
      );
      await ApiProfilePhotoRepository(_dio(adapter)).upload(
        ProfilePhotoFile(
          bytes: Uint8List.fromList([
            0x89,
            0x50,
            0x4e,
            0x47,
            0x0d,
            0x0a,
            0x1a,
            0x0a,
          ]),
          fileName: 'avatar.png',
          mimeType: 'image/png',
        ),
      );
      final request = adapter.requests.single;
      final form = request.data as FormData;
      expect(request.path, '/api/profile/photo');
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'avatar.png');
      expect(request.sendTimeout, const Duration(seconds: 60));
      expect(request.receiveTimeout, const Duration(seconds: 60));
    },
  );

  test('reads the server replacement requirement state', () async {
    final adapter = _Adapter(
      (options) async => jsonResponse(200, {
        'data': {
          'photoChangeRequested': true,
          'photoChangeReason': 'Use a recent portrait',
        },
      }),
    );
    final state = await ApiProfilePhotoRepository(_dio(adapter)).getState();
    expect(state.replacementRequired, isTrue);
    expect(state.reason, 'Use a recent portrait');
    expect(adapter.requests.single.path, '/api/profile/photo/state');
  });

  test('maps AI refusal and server reason from HTTP 400', () async {
    final adapter = _Adapter(
      (options) async => jsonResponse(400, {
        'message': 'Rejected',
        'data': {'refusedByAi': true, 'aiReason': 'Face not visible'},
      }),
    );
    await expectLater(
      ApiProfilePhotoRepository(_dio(adapter)).upload(_file),
      throwsA(
        isA<ProfilePhotoFailure>()
            .having(
              (failure) => failure.type,
              'type',
              ProfilePhotoFailureType.rejectedByAi,
            )
            .having(
              (failure) => failure.aiReason,
              'aiReason',
              'Face not visible',
            ),
      ),
    );
  });

  for (final entry in {
    400: ProfilePhotoFailureType.invalidFile,
    401: ProfilePhotoFailureType.unauthorized,
    403: ProfilePhotoFailureType.forbidden,
    413: ProfilePhotoFailureType.tooLarge,
    500: ProfilePhotoFailureType.server,
  }.entries) {
    test('maps HTTP ${entry.key}', () async {
      final adapter = _Adapter(
        (options) async => jsonResponse(entry.key, {'message': 'failure'}),
      );
      await expectLater(
        ApiProfilePhotoRepository(_dio(adapter)).upload(_file),
        throwsA(
          isA<ProfilePhotoFailure>().having(
            (failure) => failure.type,
            'type',
            entry.value,
          ),
        ),
      );
    });
  }

  test('maps a receive timeout', () async {
    final adapter = _Adapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });
    await expectLater(
      ApiProfilePhotoRepository(_dio(adapter)).upload(_file),
      throwsA(
        isA<ProfilePhotoFailure>().having(
          (failure) => failure.type,
          'type',
          ProfilePhotoFailureType.timeout,
        ),
      ),
    );
  });

  test('refreshes auth/me and invalidates the in-memory image cache', () async {
    final auth = _AuthRepo(
      const AuthUser(
        userType: 'STUDENT',
        username: 'student',
        photoUrl: '/photos/old.jpg',
      ),
    );
    final photos = _PhotoRepo();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profilePhotoRepositoryProvider.overrideWithValue(photos),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authStateProvider.notifier).checkSession();
    final subscription = container.listen(
      profilePhotoBytesProvider('old.jpg'),
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    await container.read(profilePhotoBytesProvider('old.jpg').future);
    await container.read(profilePhotoBytesProvider('old.jpg').future);
    expect(photos.getCalls, 1);
    auth.user = const AuthUser(
      userType: 'STUDENT',
      username: 'student',
      photoUrl: '/photos/new.jpg',
    );

    expect(
      await container
          .read(profilePhotoControllerProvider.notifier)
          .upload(
            _file,
            previousPhotoUrl: container.read(authStateProvider).user?.photoUrl,
            refreshUser: container
                .read(authStateProvider.notifier)
                .refreshCurrentUser,
          ),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    expect(auth.meCalls, 2);
    expect(photos.uploadCalls, 1);
    expect(photos.getCalls, 2);
    expect(container.read(authStateProvider).user?.photoUrl, '/photos/new.jpg');
  });

  test(
    'drops the auto-disposed image cache before another user signs in',
    () async {
      final auth = _AuthRepo(
        const AuthUser(
          userType: 'STUDENT',
          username: 'first',
          photoUrl: '/photos/avatar.jpg',
        ),
      );
      final photos = _PhotoRepo();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          profilePhotoRepositoryProvider.overrideWithValue(photos),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authStateProvider.notifier).checkSession();
      final subscription = container.listen(
        profilePhotoBytesProvider('avatar.jpg'),
        (_, _) {},
        fireImmediately: true,
      );
      await container.read(profilePhotoBytesProvider('avatar.jpg').future);
      subscription.close();
      await Future<void>.delayed(Duration.zero);

      await container.read(authStateProvider.notifier).logout();
      auth.user = const AuthUser(
        userType: 'STUDENT',
        username: 'second',
        photoUrl: '/photos/avatar.jpg',
      );
      await container.read(authStateProvider.notifier).checkSession();
      await container.read(profilePhotoBytesProvider('avatar.jpg').future);
      expect(photos.getCalls, 2);
    },
  );

  test('drops the image cache when the same user signs in again', () async {
    final user = const AuthUser(
      userType: 'STUDENT',
      username: 'same-user',
      photoUrl: '/photos/avatar.jpg',
    );
    final auth = _AuthRepo(user);
    final photos = _PhotoRepo();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profilePhotoRepositoryProvider.overrideWithValue(photos),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authStateProvider.notifier).checkSession();
    final subscription = container.listen(
      profilePhotoBytesProvider('avatar.jpg'),
      (_, _) {},
      fireImmediately: true,
    );
    await container.read(profilePhotoBytesProvider('avatar.jpg').future);
    subscription.close();

    await container.read(authStateProvider.notifier).logout();
    auth.user = user;
    await container.read(authStateProvider.notifier).checkSession();
    await container.read(profilePhotoBytesProvider('avatar.jpg').future);

    expect(photos.getCalls, 2);
  });

  testWidgets('shows fallback, confirms deletion and displays AI reason', (
    tester,
  ) async {
    final auth = _AuthRepo(
      const AuthUser(
        userType: 'STUDENT',
        username: 'student',
        fullName: 'Test Student',
        photoUrl: '/photos/avatar.jpg',
      ),
    );
    final photos = _PhotoRepo();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profilePhotoRepositoryProvider.overrideWithValue(photos),
        profileImagePickerProvider.overrideWithValue(_Picker()),
        scheduleRepositoryProvider.overrideWithValue(_ScheduleRepo()),
        attendanceSummaryRepositoryProvider.overrideWithValue(_SummaryRepo()),
      ],
    );
    await container.read(authStateProvider.notifier).checkSession();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StudentProfileScreen(onLoggedOut: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-photo-avatar')), findsOneWidget);
    expect(find.text('TS'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-photo-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-photo-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete your profile photo?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete photo'));
    await tester.pumpAndSettle();
    expect(photos.deleteCalls, 1);

    auth.user = const AuthUser(
      userType: 'STUDENT',
      username: 'student',
      fullName: 'Test Student',
      photoUrl: '/photos/avatar.jpg',
    );
    photos.uploadFailure = const ProfilePhotoFailure(
      ProfilePhotoFailureType.rejectedByAi,
      aiReason: 'Face not visible',
    );
    await tester.tap(find.byKey(const Key('profile-photo-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-photo-gallery')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Face not visible'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
