import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';

class DeviceHousingFilePicker implements HousingFilePicker {
  DeviceHousingFilePicker([ImagePicker? images])
    : _images = images ?? ImagePicker();

  final ImagePicker _images;

  static const _types = XTypeGroup(
    label: 'PDF, JPG, PNG',
    extensions: ['pdf', 'jpg', 'jpeg', 'png'],
    mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
    uniformTypeIdentifiers: ['com.adobe.pdf', 'public.jpeg', 'public.png'],
  );

  @override
  Future<HousingFile?> pick(HousingFileSource source) async {
    final picked = source == HousingFileSource.file
        ? await openFile(acceptedTypeGroups: const [_types])
        : await _images.pickImage(
            source: source == HousingFileSource.camera
                ? ImageSource.camera
                : ImageSource.gallery,
            // Enough to read the small print of a certificate.
            maxWidth: 2400,
            maxHeight: 2400,
            imageQuality: 85,
            requestFullMetadata: false,
          );
    if (picked == null) return null;
    try {
      return HousingFile(bytes: await picked.readAsBytes(), name: picked.name);
    } finally {
      await _discardCopy(picked.path);
    }
  }

  /// The pickers leave a copy in the app's temporary folder. An identity document or a
  /// medical paper must not stay there. Anything outside that folder is the student's own.
  Future<void> _discardCopy(String path) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final root = await (await getTemporaryDirectory()).resolveSymbolicLinks();
      final file = File(await File(path).resolveSymbolicLinks());
      if (file.path.startsWith('$root/')) await file.delete();
    } on FileSystemException {
      // Already gone, or the system cleans it.
    }
  }
}
