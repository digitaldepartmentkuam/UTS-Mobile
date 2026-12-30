import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';

const _card = '/api/auth/card';
const _receipt = '/api/dormitories-api/my/receipt';

class ApiHousingDocumentsRepository implements HousingDocumentsRepository {
  const ApiHousingDocumentsRepository(this._handler);

  /// The server's own limit (`fileRules.maxBytes`); it is checked there again.
  static const maxBytes = 10 * 1024 * 1024;

  final ApiHandler _handler;

  @override
  Future<List<HousingBenefit>> benefits() async {
    final data = await _send(
      '$_card/lists',
      'GET',
      query: {'kinds': 'benefit'},
    );
    if (data is! List) throw _unavailable;
    return [
      for (final item in data)
        if (item is Map &&
            item['code'] is String &&
            item['nameRu'] is String &&
            item['isActive'] != false)
          HousingBenefit(
            code: item['code'] as String,
            nameRu: item['nameRu'] as String,
            nameKk: _text(item['nameKz']),
            nameEn: _text(item['nameEn']),
          ),
    ];
  }

  @override
  Future<void> upload(
    HousingFileSlot slot,
    HousingFile file, {
    String? benefitCode,
  }) async {
    if (file.bytes.length > maxBytes) {
      throw const HousingUploadFailure(HousingUploadFailureKind.tooLarge);
    }
    // Decided from the content, as the server does: a wrong file never leaves the phone.
    final mime = _mimeOf(file);
    if (mime == null) {
      throw const HousingUploadFailure(HousingUploadFailureKind.wrongType);
    }
    final benefitId = slot == HousingFileSlot.benefit
        ? await _benefitId(benefitCode!)
        : null;
    await _send(
      slot.cardSlot == null ? _receipt : '$_card/files',
      'POST',
      body: FormData.fromMap({
        'kind': ?slot.cardSlot,
        'benefitId': ?benefitId,
        'file': MultipartFile.fromBytes(
          file.bytes,
          filename: file.name,
          contentType: DioMediaType.parse(mime),
        ),
      }),
      options: Options(
        extra: const {
          sessionPolicyExtraKey: SessionRequestPolicy.protected,
          // fromBytes opens a fresh stream each time, so a 401 can be repeated.
          replayableMultipartExtraKey: true,
        },
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
  }

  /// The benefit's record in the card, stated now when it is not there yet. A paper that
  /// failed to upload leaves the record, and the next attempt finds it.
  Future<String> _benefitId(String code) async {
    final known = _findBenefit(await _send(_card, 'GET'), code);
    if (known != null) return known;
    final added = _findBenefit(
      await _send('$_card/benefits', 'POST', body: {'kind': code}),
      code,
    );
    return added ?? (throw _unavailable);
  }

  String? _findBenefit(Object? card, String code) {
    final benefits = card is Map ? card['benefits'] : null;
    final items = benefits is Map ? benefits['items'] : null;
    if (items is! List) return null;
    for (final item in items) {
      if (item is Map &&
          '${item['kind']}'.toLowerCase() == code.toLowerCase()) {
        return _text(item['benefitID_Enc']);
      }
    }
    return null;
  }

  Future<Object?> _send(
    String path,
    String method, {
    Object? body,
    Map<String, dynamic>? query,
    Options? options,
  }) async {
    try {
      final response = await _handler.request<Object?>(
        path,
        method: method,
        data: body,
        queryParameters: query,
        options: options ?? protectedSessionOptions,
      );
      final envelope = response.data;
      if (envelope is! Map || envelope['success'] != true) throw _unavailable;
      return envelope['data'];
    } on ApiTransportException catch (error) {
      throw HousingUploadFailure(_kindOf(error));
    }
  }

  HousingUploadFailureKind _kindOf(ApiTransportException error) {
    final body = error.responseData;
    final details = body is Map ? body['details'] : null;
    final reason = details is Map ? details['reason'] : null;
    return switch ((error.kind, error.statusCode, error.details.code, reason)) {
      (
        ApiTransportFailureKind.connection || ApiTransportFailureKind.timeout,
        _,
        _,
        _,
      ) =>
        HousingUploadFailureKind.network,
      (_, 401, _, _) => HousingUploadFailureKind.unauthorized,
      (_, 413, _, _) || (_, _, _, 'size') => HousingUploadFailureKind.tooLarge,
      (_, _, _, 'type' || 'empty') => HousingUploadFailureKind.wrongType,
      (_, _, _, 'count') => HousingUploadFailureKind.tooMany,
      (_, _, 'file_type', _) => HousingUploadFailureKind.wrongType,
      (_, _, 'card_locked' || 'receipt_accepted', _) =>
        HousingUploadFailureKind.locked,
      (_, 429, _, _) => HousingUploadFailureKind.tooOften,
      _ => HousingUploadFailureKind.unavailable,
    };
  }

  static const _unavailable = HousingUploadFailure(
    HousingUploadFailureKind.unavailable,
  );

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static String? _mimeOf(HousingFile file) {
    bool starts(List<int> signature) =>
        file.bytes.length > signature.length &&
        signature.indexed.every((s) => file.bytes[s.$1] == s.$2);
    if (starts(const [0xff, 0xd8, 0xff])) return 'image/jpeg';
    if (starts(const [0x89, 0x50, 0x4e, 0x47])) return 'image/png';
    if (starts(const [0x25, 0x50, 0x44, 0x46])) return 'application/pdf';
    return null;
  }
}
