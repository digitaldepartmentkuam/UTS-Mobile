import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../maintenance/application/maintenance_controller.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';
import '../domain/remote_courses_repository.dart';
import 'remote_courses_providers.dart';

enum RemoteActionPhase {
  idle,
  sending,
  checking,
  uncertain,
  observed,
  advanced,
  submitted,
  accepted,
  failed,
}

class RemoteWorkState {
  const RemoteWorkState({
    this.text = '',
    this.format,
    this.files = const [],
    this.phase = RemoteActionPhase.idle,
    this.progress,
    this.failure,
    this.mayRetry = false,
  });

  final String text;
  final WorkTextFormat? format;
  final List<RemoteUpload> files;
  final RemoteActionPhase phase;
  final double? progress;
  final RemoteFailureKind? failure;
  final bool mayRetry;

  bool get busy =>
      phase == RemoteActionPhase.sending || phase == RemoteActionPhase.checking;

  RemoteWorkState withValidationFailure(RemoteFailureKind failure) => withPhase(
    switch (phase) {
      RemoteActionPhase.uncertain ||
      RemoteActionPhase.observed ||
      RemoteActionPhase.advanced => phase,
      _ => RemoteActionPhase.failed,
    },
    failure: failure,
    mayRetry: mayRetry,
  );

  RemoteWorkState withDraft({
    String? text,
    WorkTextFormat? format,
    List<RemoteUpload>? files,
  }) => RemoteWorkState(
    text: text ?? this.text,
    format: format ?? this.format,
    files: files ?? this.files,
    phase: phase,
    failure: failure,
    mayRetry: mayRetry,
  );

  RemoteWorkState withPhase(
    RemoteActionPhase phase, {
    double? progress,
    RemoteFailureKind? failure,
    bool mayRetry = false,
  }) => RemoteWorkState(
    text: text,
    format: format,
    files: files,
    phase: phase,
    progress: progress,
    failure: failure,
    mayRetry: mayRetry,
  );
}

final remoteWorkControllerProvider =
    NotifierProvider.family<RemoteWorkController, RemoteWorkState, String>(
      RemoteWorkController.new,
    );

class RemoteWorkController extends Notifier<RemoteWorkState> {
  RemoteWorkController(this.id);
  final String id;

  RemoteCancellation? _active;
  _AttemptSnapshot? _pending;
  int? _resolvedAttempt;

  bool get isAccepting => _pending?.accept == true;

  @override
  RemoteWorkState build() {
    ref.watch(remoteCoursesRepositoryProvider);
    ref.onDispose(() => _active?.cancel());
    _pending = null;
    _resolvedAttempt = null;
    return const RemoteWorkState();
  }

  void editText(String text) {
    if (!state.busy) state = state.withDraft(text: text);
  }

  void editFormat(WorkTextFormat format) {
    if (!state.busy) state = state.withDraft(format: format);
  }

  void replaceFiles(List<RemoteUpload> files) {
    if (!state.busy) state = state.withDraft(files: List.unmodifiable(files));
  }

  bool canSubmit(RemoteWork work) =>
      work.canSubmit &&
      (work.status != AssignmentStatus.returnedForRevision ||
          _hasReturnedAttempt(work)) &&
      !state.busy &&
      _allowsAction(work, accept: false) &&
      (_resolvedAttempt == null ||
          (work.status == AssignmentStatus.returnedForRevision &&
              (work.submissions.firstOrNull?.attempt ?? 0) >=
                  _resolvedAttempt!));

  bool canAccept(RemoteWork work) =>
      work.canAccept &&
      !state.busy &&
      state.phase != RemoteActionPhase.accepted &&
      _allowsAction(work, accept: true) &&
      (_resolvedAttempt == null ||
          (work.submissions.firstOrNull?.attempt ?? 0) >= _resolvedAttempt!);

  bool requiresRetryConfirmation(RemoteWork work, {bool accept = false}) {
    final pending = _pending;
    return state.phase == RemoteActionPhase.uncertain &&
        state.mayRetry &&
        pending != null &&
        pending.accept == accept &&
        pending.isUnchanged(work);
  }

  bool _allowsAction(RemoteWork work, {required bool accept}) {
    if (state.phase != RemoteActionPhase.uncertain) return true;
    final pending = _pending;
    return requiresRetryConfirmation(work, accept: accept) ||
        (pending != null &&
            !pending.accept &&
            pending.coherentAdvance(work) != null);
  }

  void cancelTransfer() {
    if (state.phase == RemoteActionPhase.sending) _active?.cancel();
  }

  Future<void> submit(
    RemoteWork work,
    RemoteUploadRules? rules, {
    bool confirmedRetry = false,
  }) async {
    final retry = requiresRetryConfirmation(work);
    if (!canSubmit(work) || (retry && !confirmedRetry)) return;
    final text = work.answerKind.showsText ? state.text.trim() : '';
    final files = work.answerKind.showsFiles
        ? state.files
        : const <RemoteUpload>[];
    if (!work.answerKind.accepts(
          hasText: text.isNotEmpty,
          hasFiles: files.isNotEmpty,
        ) ||
        (files.isNotEmpty &&
            (rules == null ||
                files.length > rules.maxFiles ||
                files.any((file) => !rules.allows(file.name, file.bytes))))) {
      state = state.withValidationFailure(RemoteFailureKind.invalid);
      return;
    }

    final suggested = work.expectedFormat;
    final format = text.isEmpty
        ? null
        : state.format ??
              (suggested == null || suggested == WorkTextFormat.unknown
                  ? WorkTextFormat.plain
                  : suggested);
    final campusOffset = ref
        .read(maintenanceProvider.notifier)
        .campusOffsetMinutes;
    final snapshot = _AttemptSnapshot(
      work,
      text.isEmpty ? null : text,
      format,
      files,
      campusOffset: campusOffset,
    );
    await _perform(snapshot, (repository, cancel) async {
      final result = await repository.submit(
        id,
        text: snapshot.text,
        format: format,
        files: files,
        cancel: cancel,
        onProgress: (sent, total) {
          if (_isLive(repository, cancel) && !cancel.isCancelled && total > 0) {
            state = state.withPhase(
              RemoteActionPhase.sending,
              progress: (sent / total).clamp(0, 1).toDouble(),
            );
          }
        },
      );
      if (_isLive(repository, cancel)) {
        _resolvedAttempt = result.attempt;
        state = const RemoteWorkState(phase: RemoteActionPhase.submitted);
      }
    }, retry: retry);
  }

  Future<void> accept(RemoteWork work, {bool confirmedRetry = false}) async {
    final retry = requiresRetryConfirmation(work, accept: true);
    if (!canAccept(work) || (retry && !confirmedRetry)) return;
    await _perform(_AttemptSnapshot(work, null, null, const [], accept: true), (
      repository,
      cancel,
    ) async {
      await repository.accept(id, cancel);
      if (_isLive(repository, cancel)) {
        state = state.withPhase(RemoteActionPhase.accepted);
      }
    }, retry: retry);
  }

  Future<void> _perform(
    _AttemptSnapshot snapshot,
    Future<void> Function(RemoteCoursesRepository, RemoteCancellation)
    operation, {
    required bool retry,
  }) async {
    final repository = ref.read(remoteCoursesRepositoryProvider);
    final cancel = RemoteCancellation();
    final previous = state;
    final previousPending = _pending;
    _active = cancel;
    _pending = snapshot;
    state = state.withPhase(RemoteActionPhase.sending);
    try {
      await operation(repository, cancel);
      if (!_isLive(repository, cancel)) return;
      _pending = null;
      _refresh();
    } on RemoteFailure catch (error) {
      if (!_isLive(repository, cancel)) return;
      if (error.uncertain || cancel.isCancelled) {
        state = state.withPhase(
          RemoteActionPhase.uncertain,
          failure: error.kind,
        );
        if (error.kind != RemoteFailureKind.maintenance) await checkStatus();
      } else if (retry) {
        _pending = previousPending;
        state = previous.withValidationFailure(error.kind);
      } else {
        _pending = null;
        state = state.withPhase(RemoteActionPhase.failed, failure: error.kind);
        if (error.kind == RemoteFailureKind.notFound) _refresh();
      }
    } finally {
      if (identical(_active, cancel)) _active = null;
    }
  }

  Future<void> checkStatus() async {
    final snapshot = _pending;
    if (snapshot == null || state.phase != RemoteActionPhase.uncertain) return;
    final repository = ref.read(remoteCoursesRepositoryProvider);
    final cancel = RemoteCancellation();
    _active = cancel;
    state = state.withPhase(RemoteActionPhase.checking);
    var unchanged = 0;
    RemoteFailureKind? failure;
    try {
      for (var read = 0; read < 3; read++) {
        if (read > 0) {
          await Future<void>.delayed(Duration(milliseconds: 500 * read));
        }
        if (!_isLive(repository, cancel)) return;
        final latest = await repository.work(id, cancel);
        if (!_isLive(repository, cancel)) return;
        if (snapshot.accept && latest.status == AssignmentStatus.accepted) {
          _pending = null;
          state = state.withPhase(RemoteActionPhase.accepted);
          return;
        }
        final advance = snapshot.accept
            ? null
            : snapshot.coherentAdvance(latest);
        if (advance != null) {
          _pending = null;
          _resolvedAttempt = advance.attempt;
          state = state.withPhase(
            snapshot.matches(advance)
                ? RemoteActionPhase.observed
                : RemoteActionPhase.advanced,
          );
          return;
        }
        unchanged = snapshot.isUnchanged(latest) ? unchanged + 1 : 0;
      }
    } on RemoteFailure catch (error) {
      failure = error.kind;
      unchanged = 0;
    } finally {
      if (_isLive(repository, cancel)) {
        _active = null;
        if (state.phase == RemoteActionPhase.checking) {
          state = state.withPhase(
            RemoteActionPhase.uncertain,
            failure: failure,
            mayRetry: unchanged == 3,
          );
        }
        _refresh();
      }
    }
  }

  bool _isLive(RemoteCoursesRepository repository, RemoteCancellation cancel) =>
      ref.mounted && repository.isCurrent && identical(_active, cancel);

  void _refresh() {
    ref.invalidate(remoteWorkProvider(id));
    ref.invalidate(remoteCoursesProvider);
  }
}

class _AttemptSnapshot {
  _AttemptSnapshot(
    this.work,
    this.text,
    this.format,
    this.files, {
    this.accept = false,
    int? campusOffset,
  }) : _campusMinute = campusOffset == null
           ? null
           : _minute(
               DateTime.now().toUtc().add(Duration(minutes: campusOffset)),
             );

  final RemoteWork work;
  final String? text;
  final WorkTextFormat? format;
  final List<RemoteUpload> files;
  final bool accept;
  final DateTime? _campusMinute;

  bool isUnchanged(RemoteWork current) {
    if (current.status != work.status ||
        !(accept ? current.canAccept : current.canSubmit)) {
      return false;
    }
    final before = work.submissions;
    final after = current.submissions;
    if (before.length != after.length) return false;
    for (var index = 0; index < before.length; index++) {
      if (before[index].attempt != after[index].attempt ||
          before[index].id != after[index].id) {
        return false;
      }
    }
    return true;
  }

  RemoteSubmission? coherentAdvance(RemoteWork current) {
    final latest = current.submissions.firstOrNull;
    if (latest == null ||
        latest.attempt <= (work.submissions.firstOrNull?.attempt ?? 0) ||
        work.submissions.any(
          (attempt) => latest.id != null && attempt.id == latest.id,
        ) ||
        DateTime.tryParse(latest.submittedAt) == null ||
        !_hasCompleteAnswer(current, latest) ||
        (latest.text == text &&
            latest.format == format &&
            latest.files.length < files.length &&
            _containsFiles(latest.files))) {
      return null;
    }
    final graded = latest.reviewDecision == 0 && latest.points != null;
    final coherent = switch (current.status) {
      AssignmentStatus.submitted => latest.reviewDecision == null,
      AssignmentStatus.returnedForRevision => _isReturnedReview(latest),
      AssignmentStatus.passedAwaitingStudent ||
      AssignmentStatus.accepted => graded,
      _ => false,
    };
    return coherent ? latest : null;
  }

  bool matches(RemoteSubmission latest) {
    if (latest.text != text ||
        latest.format != format ||
        latest.files.length != files.length) {
      return false;
    }
    final submittedAt = DateTime.tryParse('${latest.submittedAt}Z');
    if (_campusMinute != null &&
        (submittedAt == null ||
            submittedAt.isBefore(
              _campusMinute.subtract(const Duration(minutes: 1)),
            ))) {
      return false;
    }
    return _containsFiles(latest.files);
  }

  bool _containsFiles(List<RemoteFile> savedFiles) {
    final unmatched = files.toList();
    for (final file in savedFiles) {
      final index = unmatched.indexWhere(
        (saved) => saved.name == file.name && saved.bytes == file.bytes,
      );
      if (index < 0) return false;
      unmatched.removeAt(index);
    }
    return true;
  }

  static DateTime _minute(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day, date.hour, date.minute);
}

bool _hasReturnedAttempt(RemoteWork work) {
  final attempt = work.submissions.firstOrNull;
  return attempt != null &&
      _hasCompleteAnswer(work, attempt) &&
      _isReturnedReview(attempt);
}

bool _hasCompleteAnswer(RemoteWork work, RemoteSubmission attempt) =>
    work.answerKind.accepts(
      hasText: attempt.text?.trim().isNotEmpty == true,
      hasFiles: attempt.files.isNotEmpty,
    ) &&
    attempt.files.every((file) => file.bytes > 0 && file.name.isNotEmpty);

bool _isReturnedReview(RemoteSubmission attempt) =>
    attempt.reviewDecision == 1 ||
    (attempt.reviewDecision == 0 && attempt.points != null);
