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
import '../data/mobile_admissions_repository.dart';
import '../domain/admissions_draft.dart';
import '../../../student/profile/domain/person_card.dart' show RefItem;
import '../../../student/profile/data/person_card_dto.dart' show RefItemDto;

final applicantReferencesProvider = FutureProvider.autoDispose<List<RefItem>>((
  ref,
) async {
  final token = CancelToken();
  ref.onDispose(token.cancel);
  final result = await ref
      .watch(apiHandlerProvider)
      .getData<List<RefItem>>(
        '/api/admissions/public/applications/references',
        cancelToken: token,
        options: Options(
          extra: {sessionPolicyExtraKey: SessionRequestPolicy.public},
        ),
        decode: (data) => (data as List)
            .map(
              (item) =>
                  RefItemDto.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList(),
      )
      .timeout(NetworkLimits.publicOperationTimeout);
  return result.data;
});

class SubmissionFailure implements Exception {
  const SubmissionFailure(
    this.status, [
    this.retryAfter,
    this.rejected = false,
    this.code,
  ]);
  final int status;
  final int? retryAfter;
  final bool rejected;

  /// Server reason from `details.code`, e.g. `iin_invalid`.
  final String? code;
}

const _draftOperationTimeout = Duration(seconds: 10);

@visibleForTesting
Duration admissionsSubmissionTimeout = NetworkLimits.publicOperationTimeout;

final admissionsDraftRepositoryProvider = Provider<AdmissionsDraftRepository>((
  ref,
) {
  return SecureAdmissionsDraftRepository(baseUrl: AppConfig.apiBaseUrl);
});

final mobileAdmissionsRepositoryProvider = Provider(
  (ref) => MobileAdmissionsRepository(ref.watch(apiHandlerProvider)),
);

final admissionsDraftProvider =
    AsyncNotifierProvider<AdmissionsDraftController, AdmissionsDraft>(
      AdmissionsDraftController.new,
      retry: (_, _) => null,
    );

class AdmissionsDraftController extends AsyncNotifier<AdmissionsDraft> {
  @override
  Future<AdmissionsDraft> build() {
    final sessions = ref.watch(sessionCoordinatorProvider);
    final subscription = sessions.generations.listen((_) {
      final draft = state.asData?.value;
      if (draft != null) {
        state = AsyncData(draft.copy(card: ApplicantPersonalCard()));
      }
    });
    ref.onDispose(() => unawaited(subscription.cancel()));
    return ref
        .read(admissionsDraftRepositoryProvider)
        .read()
        .timeout(_draftOperationTimeout);
  }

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

  Future<void> _edit(AdmissionsDraft Function(AdmissionsDraft) update) =>
      _exclusive((current) async {
        if (!current.editable) throw StateError('Submission locked');
        await _save(update(current).copy(savedAt: DateTime.now().toUtc()));
      });
  Future<void> saveCard(ApplicantPersonalCard card) {
    final sessions = ref.read(sessionCoordinatorProvider);
    final generation = sessions.generation;
    return _exclusive((draft) async {
      if (!sessions.isCurrent(generation) || !draft.editable) {
        throw StateError('Submission locked');
      }
      state = AsyncData(draft.copy(card: card));
    });
  }

  // The paid-services contract is shared by all programmes, so choosing
  // a programme must keep the applicant's confirmation.
  Future<void> selectProgram(DraftProgram program) =>
      _edit((d) => d.copy(program: program));
  Future<void> setContractReviewed(bool reviewed) =>
      _edit((d) => d.copy(contractReviewed: reviewed));
  Future<void> reopen() => _exclusive((d) async {
    if (d.pending == null &&
        d.history.isNotEmpty &&
        d.history.first.status == 'rejected') {
      await _save(d.copy(reapplying: true));
    }
  });

  Future<ServerApplication> _post(
    String action,
    Map<String, dynamic> body,
  ) async {
    final remaining = _retryAt?.difference(DateTime.now());
    if (remaining != null && !remaining.isNegative) {
      throw SubmissionFailure(429, remaining.inSeconds + 1);
    }
    final token = CancelToken();
    try {
      final result = await ref
          .read(apiHandlerProvider)
          .postData<ServerApplication>(
            '/api/admissions/public/applications/$action',
            data: body,
            cancelToken: token,
            options: Options(
              extra: {sessionPolicyExtraKey: SessionRequestPolicy.public},
            ),
            decode: (data) {
              if (action == 'mobile/submit') {
                final capability = ApplicationToken.fromJson(data);
                if (capability.value != body['applicationToken']) {
                  throw const FormatException('Capability changed');
                }
                return ServerApplication(
                  body['secretCode'] as String,
                  Map<String, dynamic>.from((data as Map)['detail'] as Map),
                  applicationToken: capability.value,
                  expiresAt: capability.expiresAt,
                );
              }
              return ServerApplication(
                body['secretCode'] as String,
                Map<String, dynamic>.from(data as Map),
              );
            },
          )
          .timeout(
            admissionsSubmissionTimeout,
            onTimeout: () {
              token.cancel();
              throw const SubmissionFailure(0);
            },
          );
      if (result.statusCode != 200 ||
          (action == 'read' && result.data.number != body['number'])) {
        throw const SubmissionFailure(0);
      }
      return result.data;
    } on ApiTransportException catch (e) {
      throw _failure(e.statusCode, e.details.retryAfter, e.responseData);
    } on ApiEnvelopeException catch (e) {
      throw _failure(e.statusCode, e.details.retryAfter, e.responseData);
    }
  }

  SubmissionFailure _failure(int? status, int? delay, Object? body) {
    if (status == 429 && delay != null) {
      _retryAt = DateTime.now().add(Duration(seconds: delay));
    }
    final details = body is Map ? body['details'] : null;
    final code = details is Map ? details['code'] : null;
    return SubmissionFailure(
      status ?? 0,
      delay,
      status == 400 && body is Map && body['success'] == false,
      code is String ? code : null,
    );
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
      if (admissionProgramId == null || admissionProgramId.isEmpty) {
        throw const SubmissionFailure(400);
      }
      final hex = uuid.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final capability = await ref
          .read(mobileAdmissionsRepositoryProvider)
          .prepare();
      current = current.copy(
        pending: {
          'requestId':
              '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}',
          'secretCode': base64UrlEncode(bytes(32)).replaceAll('=', ''),
          'applicationToken': capability.value,
          'expiresAt': capability.expiresAt.toIso8601String(),
          'programID_Enc': admissionProgramId,
          'contractReviewed': current.contractReviewed,
          'card': current.card.toSubmissionJson(),
        },
      );
      await _save(current);
    }
    try {
      // Persist before the network call. A restart always retries the same request.
      final body = Map<String, dynamic>.from(current.pending!)
        ..remove('expiresAt');
      // A legacy uncertain request must be recovered using its original endpoint.
      final entry = await _post(
        body.containsKey('applicationToken') ? 'mobile/submit' : 'submit',
        body,
      );
      await _save(
        current.copy(
          history: [
            entry,
            ...current.history.where((old) => old.number != entry.number),
          ],
          clearPending: true,
          legacy: false,
          reapplying: false,
          clearPush: true,
          pushHandedOff: false,
        ),
        clearCard: true,
      );
    } on SubmissionFailure catch (error) {
      if (error.rejected && draft.pending == null) {
        await _save(current.copy(clearPending: true));
      } else if (error.status == 400) {
        // A validation error on a replay might concern an expired capability,
        // so it does not establish what happened to the earlier request.
        throw const SubmissionFailure(0);
      }
      rethrow;
    }
  });

  Future<ServerApplication> refresh(String number) => _exclusive((draft) async {
    final old = draft.history.firstWhere((entry) => entry.number == number);
    if (old.secret.isEmpty) return old;
    final response = await _post('read', {
      'number': number,
      'secretCode': old.secret,
    });
    final entry = response.withActivation(
      token: old.applicationToken,
      expiresAt: old.expiresAt,
      activated: old.isActivated,
    );
    await _save(
      draft.copy(
        history: [
          for (final item in draft.history)
            item.number == number ? entry : item,
        ],
      ),
    );
    return entry;
  });

  Future<void> _save(
    AdmissionsDraft next, {
    bool Function()? isCurrent,
    bool clearCard = false,
  }) async {
    if (isCurrent?.call() == false) return;
    final saved = next.copy(card: ApplicantPersonalCard());
    await ref
        .read(admissionsDraftRepositoryProvider)
        .write(saved)
        .timeout(_draftOperationTimeout);
    if (ref.mounted && isCurrent?.call() != false) {
      final card = clearCard ? null : state.asData?.value.card;
      state = AsyncData(card == null ? saved : saved.copy(card: card));
    }
  }

  Future<void> consumeActivation(String number, {required String attemptKey}) =>
      _exclusive((draft) async {
        await _save(
          draft.copy(
            history: [
              for (final entry in draft.history)
                entry.number == number
                    ? entry.withActivation(activated: true)
                    : entry,
            ],
            activationAttempts: [
              for (final key in draft.activationAttempts)
                if (key != attemptKey) key,
            ],
            clearPush: true,
            pushHandedOff: true,
          ),
        );
      });
  Future<void> markActivationAttempt(String number, {bool uncertain = true}) =>
      _exclusive((draft) async {
        await _save(
          draft.copy(
            activationAttempts: [
              ...draft.activationAttempts.where((entry) => entry != number),
              if (uncertain) number,
            ],
          ),
        );
      });
  Future<void> savePushSubscription(
    Map<String, dynamic> subscription, {
    bool Function()? isCurrent,
  }) => _exclusive(
    (draft) =>
        _save(draft.copy(pushSubscription: subscription), isCurrent: isCurrent),
  );

  Future<void> completePushHandoff({bool Function()? isCurrent}) => _exclusive(
    (draft) => _save(
      draft.copy(clearPush: true, pushHandedOff: true),
      isCurrent: isCurrent,
    ),
  );
  Future<void> resetDraft() => _exclusive((draft) async {
    if (!draft.canResetDraft) {
      throw StateError('Draft reset is not allowed');
    }

    await _save(draft.resetDraft(), clearCard: true);
  });
  Future<void> clear() async {
    await ref
        .read(admissionsDraftRepositoryProvider)
        .clear()
        .timeout(_draftOperationTimeout);
    if (ref.mounted) state = AsyncData(AdmissionsDraft());
  }
}

final admissionsDraftProgramsProvider = FutureProvider.autoDispose
    .family<ProgramsPage, int>((ref, page) async {
      final result = await ref
          .watch(programRepositoryProvider)
          .getPrograms(page: page, pageSize: 50)
          .timeout(NetworkLimits.publicOperationTimeout);

      if (ref.mounted) {
        final link = ref.keepAlive();

        final timer = Timer(const Duration(minutes: 5), link.close);

        ref.onDispose(timer.cancel);
      }

      return result;
    }, retry: (_, _) => null);
