import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../../../core/providers/api_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/network_limits.dart';
import '../../programs/application/program_providers.dart';
import '../../programs/domain/programs_page.dart';
import '../data/secure_admissions_draft_repository.dart';
import '../domain/admissions_draft.dart';
import '../../../student/profile/domain/person_card.dart' show RefItem;
import '../../../student/profile/data/person_card_dto.dart' show RefItemDto;

final applicantReferencesProvider = FutureProvider.autoDispose<List<RefItem>>((ref) async {
  final token = CancelToken();
  ref.onDispose(token.cancel);
  final result = await ref.watch(apiHandlerProvider).getData<List<RefItem>>(
    '/api/admissions/public/applications/references',
    cancelToken: token,
    options: Options(extra: {sessionPolicyExtraKey: SessionRequestPolicy.public}),
    decode: (data) => (data as List).map((item) =>
        RefItemDto.fromJson(Map<String, dynamic>.from(item as Map))).toList(),
  ).timeout(NetworkLimits.publicOperationTimeout);
  return result.data;
});

class SubmissionFailure implements Exception {
  const SubmissionFailure(this.status, [this.retryAfter]);
  final int status;
  final int? retryAfter;
}

const _draftOperationTimeout = Duration(seconds: 10);

@visibleForTesting
Duration admissionsSubmissionTimeout = NetworkLimits.publicOperationTimeout;

final admissionsDraftRepositoryProvider = Provider<AdmissionsDraftRepository>((ref) {
  return SecureAdmissionsDraftRepository(baseUrl: AppConfig.apiBaseUrl);
});

final admissionsDraftProvider = AsyncNotifierProvider<AdmissionsDraftController, AdmissionsDraft>(
  AdmissionsDraftController.new, retry: (_, _) => null,
);

class AdmissionsDraftController extends AsyncNotifier<AdmissionsDraft> {
  @override
  Future<AdmissionsDraft> build() => ref.read(admissionsDraftRepositoryProvider).read().timeout(_draftOperationTimeout);

  DateTime? _retryAt;
  Future<void> _queue = Future<void>.value();
  Future<T> _exclusive<T>(Future<T> Function(AdmissionsDraft) operation) {
    final result = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        result.complete(await operation(state.requireValue));
      } catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    return result.future;
  }

  Future<void> _edit(AdmissionsDraft Function(AdmissionsDraft) update) => _exclusive((current) async {
    if (!current.editable) throw StateError('Submission locked');
    await _save(update(current).copy(savedAt: DateTime.now().toUtc()));
  });
  Future<void> saveCard(ApplicantPersonalCard card) => _edit((d) => d.copy(card: card));
  Future<void> selectProgram(DraftProgram program) => _edit((d) => d.copy(program: program,
    contractReviewed: d.contractReviewed && d.program?.key == program.key && d.program?.label == program.label));
  Future<void> setContractReviewed(bool reviewed) => _edit((d) => d.copy(contractReviewed: reviewed));
  Future<void> reopen() => _exclusive((d) async {
    if (d.pending == null && d.history.first.status == 'rejected') await _save(d.copy(reapplying: true));
  });

  Future<ServerApplication> _post(String action, Map<String, dynamic> body) async {
    final remaining = _retryAt?.difference(DateTime.now());
    if (remaining != null && !remaining.isNegative) throw SubmissionFailure(429, remaining.inSeconds + 1);
    final token = CancelToken();
    try {
      final result = await ref.read(apiHandlerProvider).postData<ServerApplication>(
        '/api/admissions/public/applications/$action', data: body, cancelToken: token,
        options: Options(extra: {sessionPolicyExtraKey: SessionRequestPolicy.public}),
        decode: (data) => ServerApplication(body['secretCode'] as String, Map<String, dynamic>.from(data as Map)),
      ).timeout(admissionsSubmissionTimeout, onTimeout: () {
        token.cancel();
        throw const SubmissionFailure(0);
      });
      if (result.statusCode != 200 || (action == 'read' && result.data.number != body['number'])) throw const SubmissionFailure(0);
      return result.data;
    } on ApiTransportException catch (e) {
      throw _failure(e.statusCode, e.details.retryAfter);
    } on ApiEnvelopeException catch (e) {
      throw _failure(e.statusCode, e.details.retryAfter);
    }
  }

  SubmissionFailure _failure(int? status, int? delay) {
    if (status == 429 && delay != null) _retryAt = DateTime.now().add(Duration(seconds: delay));
    return SubmissionFailure(status ?? 0, delay);
  }

  Future<void> submit() => _exclusive((draft) async {
    if (!draft.canSubmit) throw const SubmissionFailure(400);
    var current = draft;
    if (current.pending == null) {
      final random = Random.secure();
      List<int> bytes(int n) => List.generate(n, (_) => random.nextInt(256));
      final uuid = bytes(16);
      uuid[6] = (uuid[6] & 15) | 64;
      uuid[8] = (uuid[8] & 63) | 128;
      final admissionProgramId = current.program?.admissionId;
      if (admissionProgramId == null || admissionProgramId.isEmpty) throw const SubmissionFailure(400);
      final hex = uuid.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      current = current.copy(pending: {
        'requestId': '${hex.substring(0,8)}-${hex.substring(8,12)}-${hex.substring(12,16)}-${hex.substring(16,20)}-${hex.substring(20)}',
        'secretCode': base64UrlEncode(bytes(32)).replaceAll('=', ''),
        'programID_Enc': admissionProgramId,
        'contractReviewed': current.contractReviewed,
        'card': current.card.toSubmissionJson(),
      });
      await _save(current);
    }
    try {
      final entry = await _post('submit', current.pending!);
      await _save(current.copy(history: [entry, ...current.history.where((old) => old.number != entry.number)],
        clearPending: true, legacy: false, reapplying: false));
    } on SubmissionFailure catch (e) {
      if (e.status == 400 || e.status == 409) await _save(current.copy(clearPending: true));
      rethrow;
    }
  });

  Future<ServerApplication> refresh(String number) => _exclusive((draft) async {
    final old = draft.history.firstWhere((entry) => entry.number == number);
    final entry = await _post('read', {'number': number, 'secretCode': old.secret});
    await _save(draft.copy(history: [for (final item in draft.history) item.number == number ? entry : item]));
    return entry;
  });

  Future<void> _save(AdmissionsDraft next) async {
    await ref.read(admissionsDraftRepositoryProvider).write(next).timeout(_draftOperationTimeout);
    if (ref.mounted) state = AsyncData(next);
  }
  Future<void> clear() async {
    await ref.read(admissionsDraftRepositoryProvider).clear().timeout(_draftOperationTimeout);
    if (ref.mounted) state = AsyncData(AdmissionsDraft());
  }
}

final admissionsDraftProgramsProvider = FutureProvider.autoDispose.family<ProgramsPage, int>(
  (ref, page) => ref.watch(programRepositoryProvider)
      .getPrograms(page: page, pageSize: 50)
      .timeout(NetworkLimits.publicOperationTimeout),
  retry: (_, _) => null,
);
