import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/session_coordinator.dart';

import '../domain/profile_photo.dart';
import '../domain/profile_photo_repository.dart';

class ApiProfilePhotoRepository implements ProfilePhotoRepository {
  ApiProfilePhotoRepository(this._dio);

  static const maxUploadBytes = 10 * 1024 * 1024;
  static const _allowedMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  final Dio _dio;

  @override
  Future<Uint8List> getPhoto(String fileName) async {
    final safeName = profilePhotoFileName(fileName);
    if (safeName == null) {
      throw const ProfilePhotoFailure(ProfilePhotoFailureType.invalidFile);
    }
    try {
      final response = await _dio.get<List<int>>(
        '/api/profile/photo/${Uri.encodeComponent(safeName)}',
        options: Options(
          responseType: ResponseType.bytes,
          extra: const {
            sessionPolicyExtraKey: SessionRequestPolicy.protected,
          },
        ),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (error) {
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
      await _dio.post<Map<String, dynamic>>(
        '/api/profile/photo',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            file.bytes,
            filename: file.fileName,
            contentType: DioMediaType.parse(file.mimeType),
          ),
        }),
        options: Options(
          extra: const {
            sessionPolicyExtraKey: SessionRequestPolicy.protected,
          },
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
    } on DioException catch (error) {
      throw _failureFor(error);
    }
  }

  @override
  Future<void> delete() async {
    try {
      await _dio.delete<void>(
        '/api/profile/photo',
        options: protectedSessionOptions,
      );
    } on DioException catch (error) {
      throw _failureFor(error);
    }
  }

  @override
  Future<ProfilePhotoRequirement> getState() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/profile/photo/state',
        options: protectedSessionOptions,
      );
      final data = response.data?['data'];
      final map = data is Map<String, dynamic>
          ? data
          : const <String, dynamic>{};
      return ProfilePhotoRequirement(
        replacementRequired:
            map['photoChangeRequested'] == true ||
            map['replacementRequired'] == true,
        reason: (map['photoChangeReason'] ?? map['reason']) as String?,
      );
    } on DioException catch (error) {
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

  ProfilePhotoFailure _failureFor(DioException error) {
    final body = error.response?.data;
    final map = body is Map<String, dynamic> ? body : null;
    final data = map?['data'];
    final details = data is Map<String, dynamic> ? data : null;
    if (error.response?.statusCode == 400 && details?['refusedByAi'] == true) {
      return ProfilePhotoFailure(
        ProfilePhotoFailureType.rejectedByAi,
        message: map?['message'] as String?,
        aiReason: details?['aiReason'] as String?,
      );
    }
    return ProfilePhotoFailure(switch (error.response?.statusCode) {
      400 => ProfilePhotoFailureType.invalidFile,
      401 => ProfilePhotoFailureType.unauthorized,
      403 => ProfilePhotoFailureType.forbidden,
      413 => ProfilePhotoFailureType.tooLarge,
      final status? when status >= 500 => ProfilePhotoFailureType.server,
      _
          when error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.sendTimeout ||
              error.type == DioExceptionType.receiveTimeout =>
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
