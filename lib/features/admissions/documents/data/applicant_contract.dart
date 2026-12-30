import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../../../core/providers/api_providers.dart';

class ApplicantContract {
  const ApplicantContract(
    this.id,
    this.fileName,
    this.sizeBytes,
    this.uploadedAt,
  );
  final String id;
  final String fileName;
  final int sizeBytes;
  final DateTime uploadedAt;

  static ApplicantContract? decode(Object? value) {
    if (value == null) return null;
    if (value
        case {
          'id_Enc': String id,
          'fileName': String name,
          'sizeBytes': int size,
          'uploadedAt': String date,
          'contentType': 'application/pdf',
        }
        when id.isNotEmpty && name.isNotEmpty && size > 0) {
      return ApplicantContract(id, name, size, DateTime.parse(date).toUtc());
    }
    throw const FormatException('Invalid contract metadata');
  }
}

class ContractNotPublished implements Exception {}

class InvalidContractPdf implements Exception {}

final contractRepositoryProvider = Provider(
  (ref) => ApplicantContractRepository(ref.watch(apiHandlerProvider)),
);
final applicantContractProvider =
    FutureProvider.autoDispose<ApplicantContract?>(
      (ref) => ref.watch(contractRepositoryProvider).metadata(),
      retry: (_, _) => null,
    );

class ApplicantContractRepository {
  ApplicantContractRepository(this.handler);
  final ApiHandler handler;
  static const path = '/api/admissions/public/contract';

  Future<ApplicantContract?> metadata() async => (await handler.getData(
    path,
    options: sessionOptions(SessionRequestPolicy.public),
    allowNullData: true,
    decode: ApplicantContract.decode,
  )).data;

  // Sequence cache changes across logout and subsequent sign-in.
  static Future<void> _pending = Future.value();
  static int _generation = 0;
  static Future<T> _queue<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  static Future<Directory> _directory() async =>
      Directory('${(await getTemporaryDirectory()).path}/applicant-contract');
  static Future<void> clearCache() {
    _generation++;
    return _queue(() async {
      final dir = await _directory();
      if (await dir.exists()) await dir.delete(recursive: true);
    });
  }

  Future<List<int>> download(
    ApplicantContract info,
    CancelToken cancel,
    ProgressCallback progress,
  ) async {
    final Response<Object?> response;
    try {
      response = await handler.request<Object?>(
        '$path/file',
        method: 'GET',
        options: sessionOptions(SessionRequestPolicy.public)
            .copyWith(responseType: ResponseType.bytes),
        cancelToken: cancel,
        onReceiveProgress: progress,
      );
    } on ApiTransportException catch (e) {
      if (e.statusCode == 404) {
        if (e.details.code == 'not_found') throw ContractNotPublished();
        final body = e.responseData;
        if (body is List<int>) {
          try {
            if (jsonDecode(utf8.decode(body)) case {
              'details': {'code': 'not_found'},
            }) {
              throw ContractNotPublished();
            }
          } on FormatException {
            // A proxy can send an HTML error page.
          }
        }
      }
      rethrow;
    }
    final bytes = response.data;
    if (bytes is! List<int> ||
        bytes.length != info.sizeBytes ||
        !ascii
            .decode(bytes.take(5).toList(), allowInvalid: true)
            .startsWith('%PDF-')) {
      throw InvalidContractPdf();
    }
    return bytes;
  }

  Future<File> file(
    ApplicantContract info,
    CancelToken cancel,
    ProgressCallback progress, {
    bool force = false,
  }) {
    final generation = _generation;
    return _queue(() async {
      void ensureActive() {
        if (cancel.isCancelled || generation != _generation) {
          throw StateError('Session changed');
        }
      }

      ensureActive();
      final dir = await _directory();
      await dir.create(recursive: true);
      final hash = await Sha256().hash(utf8.encode(info.id));
      final key = hash.bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      final file = File('${dir.path}/$key.pdf');
      if (!force &&
          await file.exists() &&
          await file.length() == info.sizeBytes) {
        return file;
      }
      final bytes = await download(info, cancel, progress);
      // The file endpoint always returns the latest upload, even if the card is older.
      final latest = await metadata();
      if (latest == null) throw ContractNotPublished();
      if (latest.id != info.id) throw StateError('Contract changed');
      ensureActive();
      final temp = File('${file.path}.part');
      await temp.writeAsBytes(bytes, flush: true);
      ensureActive();
      await temp.rename(file.path);
      await for (final old in dir.list()) {
        if (old is File && old.path != file.path) await old.delete();
      }
      return file;
    });
  }
}
