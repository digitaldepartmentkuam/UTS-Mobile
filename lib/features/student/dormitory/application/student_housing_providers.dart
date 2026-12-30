import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_housing_documents_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_student_housing_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/data/device_housing_file_picker.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';

final studentHousingRepositoryProvider = Provider<StudentHousingRepository>(
  (ref) => ApiStudentHousingRepository(ref.watch(apiHandlerProvider)),
);

final housingDocumentsRepositoryProvider = Provider<HousingDocumentsRepository>(
  (ref) => ApiHousingDocumentsRepository(ref.watch(apiHandlerProvider)),
);

final housingFilePickerProvider = Provider<HousingFilePicker>(
  (ref) => DeviceHousingFilePicker(),
);

/// Free rooms on the floors the student may choose; reloaded after every choice.
final housingRoomsProvider =
    FutureProvider.autoDispose<List<BuildingRoomOptions>>(
      (ref) => ref.watch(studentHousingRepositoryProvider).rooms(),
      retry: (_, _) => null,
    );

/// One room opened from the list, with its beds; fresh on every opening.
final housingRoomDetailsProvider = FutureProvider.autoDispose
    .family<RoomDetails, String>(
      (ref, roomId) =>
          ref.watch(studentHousingRepositoryProvider).roomDetails(roomId),
      retry: (_, _) => null,
    );

class MyHousingController extends AsyncNotifier<MyHousing> {
  @override
  Future<MyHousing> build() =>
      ref.read(studentHousingRepositoryProvider).load();

  /// Records [bedId] as the bed the student would like. The warden decides.
  Future<HousingFailure?> wish(String bedId) =>
      _change((repo) => repo.wish(bedId));

  Future<HousingFailure?> withdraw() => _change((repo) => repo.withdraw());

  /// The same page with fresh data, without the full-screen spinner in between.
  Future<void> reload() async {
    try {
      final fresh = await ref.read(studentHousingRepositoryProvider).load();
      if (ref.mounted) state = AsyncData(fresh);
    } on HousingFailure {
      if (ref.mounted) ref.invalidateSelf();
    }
  }

  /// Asks for the application to sign.
  Future<HousingFailure?> preparePaper() =>
      _change((repo) => repo.preparePaper());

  Future<HousingFailure?> _change(
    Future<MyHousing> Function(StudentHousingRepository repo) action,
  ) async {
    try {
      state = AsyncData(
        await action(ref.read(studentHousingRepositoryProvider)),
      );
      ref.invalidate(housingRoomsProvider);
      ref.invalidate(housingRoomDetailsProvider);
      return null;
    } on HousingFailure catch (failure) {
      // The page may be out of date (somebody moved in, the warden checked us in): reload it.
      ref.invalidate(housingRoomsProvider);
      ref.invalidate(housingRoomDetailsProvider);
      if (failure.kind == HousingFailureKind.alreadyResiding ||
          failure.kind == HousingFailureKind.noWish) {
        ref.invalidateSelf();
      }
      return failure;
    }
  }
}

final myHousingProvider = AsyncNotifierProvider<MyHousingController, MyHousing>(
  MyHousingController.new,
  retry: (_, _) => null,
);
