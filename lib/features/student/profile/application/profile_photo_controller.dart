import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../auth/application/auth_controller.dart';
import '../data/api_profile_photo_repository.dart';
import '../domain/profile_photo.dart';
import '../domain/profile_photo_repository.dart';

final profilePhotoRepositoryProvider = Provider<ProfilePhotoRepository>((ref) {
  return ApiProfilePhotoRepository(ref.watch(dioProvider));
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

class ProfilePhotoController extends Notifier<ProfilePhotoActionState> {
  @override
  ProfilePhotoActionState build() {
    ref.listen(authStateProvider, (previous, next) {
      if (previous?.user?.username != next.user?.username ||
          next.status != AuthStatus.authenticated) {
        state = const ProfilePhotoActionState();
      }
    });
    return const ProfilePhotoActionState();
  }

  Future<bool> upload(ProfilePhotoFile file) async {
    if (state.isBusy) return false;
    final oldName = profilePhotoFileName(
      ref.read(authStateProvider).user?.photoUrl,
    );
    state = const ProfilePhotoActionState(action: ProfilePhotoAction.uploading);
    try {
      await ref.read(profilePhotoRepositoryProvider).upload(file);
      final user = await ref
          .read(authStateProvider.notifier)
          .refreshCurrentUser();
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
      state = ProfilePhotoActionState(failure: failure);
      return false;
    } catch (_) {
      state = const ProfilePhotoActionState(
        failure: ProfilePhotoFailure(ProfilePhotoFailureType.unknown),
      );
      return false;
    }
  }

  Future<bool> delete() async {
    if (state.isBusy) return false;
    final oldName = profilePhotoFileName(
      ref.read(authStateProvider).user?.photoUrl,
    );
    state = const ProfilePhotoActionState(action: ProfilePhotoAction.deleting);
    try {
      await ref.read(profilePhotoRepositoryProvider).delete();
      final user = await ref
          .read(authStateProvider.notifier)
          .refreshCurrentUser();
      if (user == null) {
        throw const ProfilePhotoFailure(ProfilePhotoFailureType.unknown);
      }
      if (oldName != null) ref.invalidate(profilePhotoBytesProvider(oldName));
      ref.invalidate(profilePhotoRequirementProvider);
      state = const ProfilePhotoActionState();
      return true;
    } on ProfilePhotoFailure catch (failure) {
      state = ProfilePhotoActionState(failure: failure);
      return false;
    } catch (_) {
      state = const ProfilePhotoActionState(
        failure: ProfilePhotoFailure(ProfilePhotoFailureType.unknown),
      );
      return false;
    }
  }
}

abstract interface class ProfileImagePicker {
  Future<ProfilePhotoFile?> pick(ImageSource source);
}

class DeviceProfileImagePicker implements ProfileImagePicker {
  DeviceProfileImagePicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<ProfilePhotoFile?> pick(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
      requestFullMetadata: false,
    );
    if (image == null) return null;
    final mimeType = image.mimeType ?? _mimeFromName(image.name);
    return ProfilePhotoFile(
      bytes: await image.readAsBytes(),
      fileName: image.name,
      mimeType: mimeType ?? 'application/octet-stream',
    );
  }

  String? _mimeFromName(String name) =>
      switch (name.split('.').last.toLowerCase()) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
}

final profileImagePickerProvider = Provider<ProfileImagePicker>((ref) {
  return DeviceProfileImagePicker();
});
