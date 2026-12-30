import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/network_limits.dart';
import '../../../../core/network/session_coordinator.dart';

class PublicDocument {
  PublicDocument(Map<String, dynamic> value)
    : id = value['id_Enc'] as String,
      name = value['name'] as String,
      required = value['isRequired'] as bool,
      quantity = value['quantity'] as int,
      form = value['submissionForm'] as String,
      hasTemplate = value['hasTemplate'] as bool,
      templateName = value['templateFileName'] as String?;
  final String id, name, form;
  final bool required, hasTemplate;
  final int quantity;
  final String? templateName;
}

class DocumentsFailure implements Exception {
  const DocumentsFailure(this.code, {this.retryAt});
  final String code;
  final DateTime? retryAt;
}

class DocumentTemplate {
  const DocumentTemplate(this.bytes, this.name);
  final List<int> bytes;
  final String name;
}

class PublicDocumentsRepository {
  PublicDocumentsRepository(
    this.handler, {
    this.deadline = NetworkLimits.publicOperationTimeout,
  });
  final ApiHandler handler;
  final Duration deadline;

  Future<Response<Object?>> _get(
    String path,
    Map<String, dynamic> query, {
    bool binary = false,
  }) async {
    final cancel = CancelToken();
    var tooLarge = false;
    try {
      return await handler
          .request<Object?>(
            path,
            method: 'GET',
            queryParameters: query,
            cancelToken: cancel,
            onReceiveProgress: binary
                ? (received, total) {
                    if (received > NetworkLimits.templateMaxBytes ||
                        total > NetworkLimits.templateMaxBytes) {
                      tooLarge = true;
                      cancel.cancel('Template size limit exceeded');
                    }
                  }
                : null,
            options: sessionOptions(SessionRequestPolicy.public).copyWith(
              responseType: binary ? ResponseType.bytes : ResponseType.json,
              validateStatus: (_) => true,
            ),
          )
          .timeout(
            deadline,
            onTimeout: () {
              cancel.cancel('Documents deadline exceeded');
              throw const DocumentsFailure('timeout');
            },
          );
    } on ApiTransportException {
      throw DocumentsFailure(tooLarge ? 'too_large' : 'network');
    }
  }

  void _check(Response<Object?> response, Object? body) {
    if ((response.statusCode ?? 500) >= 400 ||
        body is Map && body['success'] == false) {
      final details = body is Map ? body['details'] : null;
      final code = details is Map ? details['code'] as String? : null;
      final delay = ApiErrorDetails(body, response.headers).retryAfter;
      throw DocumentsFailure(
        code ?? 'error',
        retryAt: delay == null
            ? null
            : DateTime.now().toUtc().add(Duration(seconds: delay)),
      );
    }
  }

  Future<List<PublicDocument>> list(String level) async {
    if (!['bachelor', 'master', 'doctoral'].contains(level)) {
      throw const DocumentsFailure('invalid_request');
    }
    final response = await _get('/api/admissions/public/documents', {
      'educationLevel': level,
    });
    if (response.statusCode == 404 && response.data is! Map) {
      throw const DocumentsFailure('endpoint_unavailable');
    }
    _check(response, response.data);
    try {
      final envelope = response.data as Map;
      if (envelope['success'] != true) throw const FormatException();
      final data = envelope['data'] as Map;
      if (data['educationLevel'] != level) throw const FormatException();
      return (data['items'] as List)
          .map((v) => PublicDocument(Map<String, dynamic>.from(v as Map)))
          .toList();
    } catch (_) {
      throw const DocumentsFailure('error');
    }
  }

  Future<DocumentTemplate> template(PublicDocument document) async {
    return _download('/api/admissions/public/documents/template', {
      'idEnc': document.id,
    }, document.templateName);
  }

  Future<DocumentTemplate> _download(
    String path,
    Map<String, dynamic> query,
    String? templateName,
  ) async {
    final response = await _get(path, query, binary: true);
    if (response.data is! List<int>) throw const DocumentsFailure('error');
    final bytes = response.data as List<int>;
    if (bytes.length > NetworkLimits.templateMaxBytes) {
      throw const DocumentsFailure('too_large');
    }
    final type = response.headers
        .value('content-type')
        ?.split(';')
        .first
        .toLowerCase();
    Object? body;
    if (type == 'application/json' || (response.statusCode ?? 500) >= 400) {
      try {
        body = jsonDecode(utf8.decode(bytes));
      } catch (_) {}
      _check(response, body);
      throw const DocumentsFailure('error');
    }
    _check(response, null);
    const extensions = {
      'application/pdf': '.pdf',
      'application/msword': '.doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
          '.docx',
    };
    // Some file stores serve attachments as generic binary data.
    final generic = type == null || type == 'application/octet-stream';
    final extension =
        extensions[type] ??
        (generic &&
                bytes.length >= 5 &&
                ascii.decode(bytes.take(5).toList(), allowInvalid: true) ==
                    '%PDF-'
            ? '.pdf'
            : null);
    if (extension == null || bytes.isEmpty) {
      throw const DocumentsFailure('error');
    }
    final disposition = response.headers.value('content-disposition') ?? '';
    final encoded = RegExp(
      "filename\\*=UTF-8''([^;]+)",
      caseSensitive: false,
    ).firstMatch(disposition);
    final plain = RegExp(
      r'filename="([^"]+)"|filename=([^;]+)',
      caseSensitive: false,
    ).firstMatch(disposition);
    String? name;
    try {
      name = encoded == null
          ? plain?.group(1) ?? plain?.group(2)
          : Uri.decodeComponent(encoded.group(1)!);
    } catch (_) {}
    name = (name ?? templateName ?? 'template$extension')
        .split(RegExp(r'[/\\]'))
        .last
        .replaceAll(RegExp(r'[<>:"|?*\x00-\x1f]'), '_')
        .trim();
    if (name.isEmpty) name = 'template$extension';
    if (!name.toLowerCase().endsWith(extension)) name = '$name$extension';
    return DocumentTemplate(bytes, name);
  }
}
