import 'dart:typed_data';

import 'profile_photo.dart';

/// Контракт загрузки, проверки, обновления и удаления фотографии профиля.
///
/// Upload является изменяющей multipart-операцией и никогда не повторяется
/// автоматически.
abstract interface class ProfilePhotoRepository {
  Future<Uint8List> getPhoto(String fileName);
  Future<void> upload(ProfilePhotoFile file);
  Future<void> delete();
  Future<ProfilePhotoRequirement> getState();
}
