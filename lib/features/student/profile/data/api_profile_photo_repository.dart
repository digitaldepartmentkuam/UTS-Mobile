import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';

import '../domain/profile_photo.dart';
import '../domain/profile_photo_repository.dart';

/// Dio-реализация binary/multipart операций фотографии профиля.
///
/// ApiHandler выполняет raw binary/multipart HTTP, а ограничения файлов,
/// verdict модерации и typed failures остаются в репозитории.
class ApiProfilePhotoRepository implements ProfilePhotoRepository {
  ApiProfilePhotoRepository(Dio dio) : this.withHandler(ApiHandler(dio));
  ApiProfilePhotoRepository.withHandler(this._handler);

  static const maxUploadBytes = 10 * 1024 * 1024;
  static const _allowedMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  final ApiHandler _handler;

  @override
  Future<Uint8List> getPhoto(String fileName) async {
    final safeName = profilePhotoFileName(fileName);
    if (safeName == null) {
      throw const ProfilePhotoFailure(ProfilePhotoFailureType.invalidFile);
    }
    try {
      final response = await _handler.request<List<int>>(
        '/api/profile/photo/${Uri.encodeComponent(safeName)}',
        method: 'GET',
        options: Options(
          responseType: ResponseType.bytes,
          extra: const {sessionPolicyExtraKey: SessionRequestPolicy.protected},
        ),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on ApiTransportException catch (error) {
      throw _failureFor(error);
    }
  }

  @override
  Future<void> upload(ProfilePhotoFile file) async {
    if (!_allowedMimeTypes.contains(file.mimeType) ||
        !_extensionMatches(file.fileName, file.mimeType) ||
        !_hasValidSignature(file.bytes, file.mimeType)) {
      throw const ProfilePhotoFailure(ProfilePhotoFailureType.invalidFile);
    }
    if (file.bytes.length > maxUploadBytes) {
      throw const ProfilePhotoFailure(ProfilePhotoFailureType.tooLarge);
    }
    try {
      await _handler.request<Map<String, dynamic>>(
        '/api/profile/photo',
        method: 'POST',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            file.bytes,
            filename: file.fileName,
            contentType: DioMediaType.parse(file.mimeType),
          ),
        }),
        options: Options(
          extra: const {sessionPolicyExtraKey: SessionRequestPolicy.protected},
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
    } on ApiTransportException catch (error) {
      throw _failureFor(error);
    }
  }

  @override
  Future<void> delete() async {
    try {
      await _handler.request<void>(
        '/api/profile/photo',
        method: 'DELETE',
        options: protectedSessionOptions,
      );
    } on ApiTransportException catch (error) {
      throw _failureFor(error);
    }
  }

  @override
  Future<ProfilePhotoRequirement> getState() async {
    try {
      final response = await _handler.request<Map<String, dynamic>>(
        '/api/profile/photo/state',
        method: 'GET',
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
      if (response.data?['success'] == false ||
          data is! Map<String, dynamic> ||
          !(data['photoChangeRequested'] is bool ||
              data['replacementRequired'] is bool) ||
          [
            'photoChangeRequested',
            'replacementRequired',
          ].any((key) => data.containsKey(key) && data[key] is! bool) ||
          [
            'photoChangeReason',
            'reason',
          ].any((key) => data[key] != null && data[key] is! String)) {
        throw const ProfilePhotoFailure(ProfilePhotoFailureType.unknown);
      }
      final map = data;
      return ProfilePhotoRequirement(
        replacementRequired:
            map['photoChangeRequested'] == true ||
            map['replacementRequired'] == true,
        reason: (map['photoChangeReason'] ?? map['reason']) as String?,
      );
    } on ApiTransportException catch (error) {
      throw _failureFor(error);
    }
  }

  bool _extensionMatches(String name, String mimeType) {
    final extension = name.split('.').last.toLowerCase();
    return switch (mimeType) {
      'image/jpeg' => extension == 'jpg' || extension == 'jpeg',
      'image/png' => extension == 'png',
      'image/webp' => extension == 'webp',
      _ => false,
    };
  }

  bool _hasValidSignature(Uint8List bytes, String mimeType) =>
      switch (mimeType) {
        'image/jpeg' =>
          bytes.length >= 3 &&
              bytes[0] == 0xff &&
              bytes[1] == 0xd8 &&
              bytes[2] == 0xff,
        'image/png' =>
          bytes.length >= 8 &&
              bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4e &&
              bytes[3] == 0x47 &&
              bytes[4] == 0x0d &&
              bytes[5] == 0x0a &&
              bytes[6] == 0x1a &&
              bytes[7] == 0x0a,
        'image/webp' =>
          bytes.length >= 12 &&
              String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
              String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP',
        _ => false,
      };

  ProfilePhotoFailure _failureFor(ApiTransportException error) {
    final body = error.responseData;
    final map = body is Map<String, dynamic> ? body : null;
    final data = map?['data'];
    final details = data is Map<String, dynamic> ? data : null;
    if (error.statusCode == 400 && details?['refusedByAi'] == true) {
      return ProfilePhotoFailure(
        ProfilePhotoFailureType.rejectedByAi,
        message: map?['message'] as String?,
        aiReason: details?['aiReason'] as String?,
      );
    }
    return ProfilePhotoFailure(switch (error.statusCode) {
      400 => ProfilePhotoFailureType.invalidFile,
      401 => ProfilePhotoFailureType.unauthorized,
      403 => ProfilePhotoFailureType.forbidden,
      413 => ProfilePhotoFailureType.tooLarge,
      final status? when status >= 500 => ProfilePhotoFailureType.server,
      _ when error.kind == ApiTransportFailureKind.timeout =>
        ProfilePhotoFailureType.timeout,
      _ => ProfilePhotoFailureType.unknown,
    }, message: map?['message'] as String?);
  }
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
