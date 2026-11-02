import 'dart:typed_data';

enum ProfilePhotoFailureType {
  invalidFile,
  tooLarge,
  unauthorized,
  forbidden,
  rejectedByAi,
  timeout,
  server,
  unknown,
}

class ProfilePhotoFailure implements Exception {
  const ProfilePhotoFailure(this.type, {this.message, this.aiReason});

  final ProfilePhotoFailureType type;
  final String? message;
  final String? aiReason;
}

class ProfilePhotoFile {
  const ProfilePhotoFile({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

class ProfilePhotoRequirement {
  const ProfilePhotoRequirement({
    required this.replacementRequired,
    this.reason,
  });

  final bool replacementRequired;
  final String? reason;
}
