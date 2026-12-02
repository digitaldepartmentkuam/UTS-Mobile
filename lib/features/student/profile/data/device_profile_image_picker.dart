import 'package:image_picker/image_picker.dart';

import '../domain/profile_image_picker.dart';
import '../domain/profile_photo.dart';

class DeviceProfileImagePicker implements ProfileImagePicker {
  DeviceProfileImagePicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<ProfilePhotoFile?> pick(ProfileImageSource source) async {
    final image = await _picker.pickImage(
      source: source == ProfileImageSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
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
