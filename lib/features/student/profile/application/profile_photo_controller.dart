import 'dart:typed_data';

import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device_profile_image_picker.dart';
import '../domain/profile_image_picker.dart';
export '../domain/profile_image_picker.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_profile_photo_repository.dart';
import '../domain/profile_photo.dart';
import '../domain/profile_photo_repository.dart';

final profilePhotoRepositoryProvider = Provider<ProfilePhotoRepository>((ref) {
  return ApiProfilePhotoRepository.withHandler(ref.watch(apiHandlerProvider));
});

final profilePhotoBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, fileName) {
      return ref.watch(profilePhotoRepositoryProvider).getPhoto(fileName);
    });

final profilePhotoRequirementProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(profilePhotoRepositoryProvider).getState();
});

enum ProfilePhotoAction { idle, uploading, deleting }

class ProfilePhotoActionState {
  const ProfilePhotoActionState({
    this.action = ProfilePhotoAction.idle,
    this.failure,
  });

  final ProfilePhotoAction action;
  final ProfilePhotoFailure? failure;
  bool get isBusy => action != ProfilePhotoAction.idle;
}

final profilePhotoControllerProvider =
    NotifierProvider<ProfilePhotoController, ProfilePhotoActionState>(
      ProfilePhotoController.new,
    );

/// Координирует выбор файла и одну активную операцию изменения фотографии.
///
/// После успешной мутации синхронизирует AuthUser, не сохраняя содержимое
/// изображения в Riverpod state.
class ProfilePhotoController extends Notifier<ProfilePhotoActionState> {
  int _epoch = 0;
  @override
  ProfilePhotoActionState build() {
    ++_epoch;
    ref.onDispose(() => ++_epoch);
    return const ProfilePhotoActionState();
  }

  bool _current(int epoch) => ref.mounted && epoch == _epoch;

  Future<bool> upload(ProfilePhotoFile file) async {
    if (state.isBusy) return false;
    final epoch = _epoch;
    final oldName = profilePhotoFileName(
      ref.read(authStateProvider).user?.photoUrl,
    );
    state = const ProfilePhotoActionState(action: ProfilePhotoAction.uploading);
    try {
      await ref.read(profilePhotoRepositoryProvider).upload(file);
      if (!_current(epoch)) return false;
      final user = await ref
          .read(authStateProvider.notifier)
          .refreshCurrentUser();
      if (!_current(epoch)) return false;
      if (user == null) {
        throw const ProfilePhotoFailure(ProfilePhotoFailureType.unknown);
      }
      if (oldName != null) ref.invalidate(profilePhotoBytesProvider(oldName));
      final newName = profilePhotoFileName(user.photoUrl);
      if (newName != null) ref.invalidate(profilePhotoBytesProvider(newName));
      ref.invalidate(profilePhotoRequirementProvider);
      state = const ProfilePhotoActionState();
      return true;
    } on ProfilePhotoFailure catch (failure) {
      if (!_current(epoch)) return false;
      state = ProfilePhotoActionState(failure: failure);
      return false;
    } catch (_) {
      if (!_current(epoch)) return false;
      state = const ProfilePhotoActionState(
        failure: ProfilePhotoFailure(ProfilePhotoFailureType.unknown),
      );
      return false;
    }
  }

  Future<bool> delete() async {
    if (state.isBusy) return false;
    final epoch = _epoch;
    final oldName = profilePhotoFileName(
      ref.read(authStateProvider).user?.photoUrl,
    );
    state = const ProfilePhotoActionState(action: ProfilePhotoAction.deleting);
    try {
      await ref.read(profilePhotoRepositoryProvider).delete();
      if (!_current(epoch)) return false;
      final user = await ref
          .read(authStateProvider.notifier)
          .refreshCurrentUser();
      if (!_current(epoch)) return false;
      if (user == null) {
        throw const ProfilePhotoFailure(ProfilePhotoFailureType.unknown);
      }
      if (oldName != null) ref.invalidate(profilePhotoBytesProvider(oldName));
      ref.invalidate(profilePhotoRequirementProvider);
      state = const ProfilePhotoActionState();
      return true;
    } on ProfilePhotoFailure catch (failure) {
      if (!_current(epoch)) return false;
      state = ProfilePhotoActionState(failure: failure);
      return false;
    } catch (_) {
      if (!_current(epoch)) return false;
      state = const ProfilePhotoActionState(
        failure: ProfilePhotoFailure(ProfilePhotoFailureType.unknown),
      );
      return false;
    }
  }
}

final profileImagePickerProvider = Provider<ProfileImagePicker>((ref) {
  return DeviceProfileImagePicker();
});
