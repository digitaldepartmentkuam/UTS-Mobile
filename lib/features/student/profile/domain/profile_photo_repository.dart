import 'dart:typed_data';

import 'profile_photo.dart';

abstract interface class ProfilePhotoRepository {
  Future<Uint8List> getPhoto(String fileName);
  Future<void> upload(ProfilePhotoFile file);
  Future<void> delete();
  Future<ProfilePhotoRequirement> getState();
}
