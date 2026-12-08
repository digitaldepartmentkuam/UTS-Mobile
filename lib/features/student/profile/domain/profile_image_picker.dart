import 'profile_photo.dart';

enum ProfileImageSource { camera, gallery }

abstract interface class ProfileImagePicker {
  Future<ProfilePhotoFile?> pick(ProfileImageSource source);
}
