import 'dart:typed_data';

/// Контекстная классификация ошибок photo API.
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

/// Typed failure операции с фотографией профиля.
class ProfilePhotoFailure implements Exception {
  const ProfilePhotoFailure(this.type, {this.message, this.aiReason});

  final ProfilePhotoFailureType type;
  final String? message;
  final String? aiReason;
}

/// Проверенный локальный файл, подготовленный к multipart upload.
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

/// Серверное требование заменить фотографию и безопасная причина модерации.
class ProfilePhotoRequirement {
  const ProfilePhotoRequirement({
    required this.replacementRequired,
    this.reason,
  });

  final bool replacementRequired;
  final String? reason;
}

String? profilePhotoFileName(String? photoUrl) {
  final value = photoUrl?.trim();
  if (value == null || value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.query.isNotEmpty) {
    return null;
  }
  final segments = uri.pathSegments.where((segment) => segment.isNotEmpty);
  if (segments.isEmpty) return null;
  final name = segments.last;
  if (name == '.' || name == '..' || name.contains('\\')) return null;
  final extension = name.split('.').last.toLowerCase();
  if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) return null;
  return name;
}
