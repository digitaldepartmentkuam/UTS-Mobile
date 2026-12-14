import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../application/remote_courses_providers.dart';
import '../application/remote_work_controller.dart';
import '../domain/remote_course.dart';
import '../domain/remote_course_failure.dart';
import 'remote_course_formatters.dart';
import 'widgets/remote_course_layout.dart';
import 'widgets/remote_work_answer_form.dart';
import 'widgets/remote_work_attachments.dart';
import 'widgets/remote_work_content.dart';

class RemoteWorkScreen extends ConsumerWidget {
  const RemoteWorkScreen({super.key, required this.id, required this.subject});
  final String id, subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final result = ref.watch(remoteWorkProvider(id));
    final action = ref.watch(remoteWorkControllerProvider(id));
    final controller = ref.read(remoteWorkControllerProvider(id).notifier);
    final work = result.value;

    Future<void> refresh() async {
      try {
        final provider = remoteWorkProvider(id);
        ref.invalidate(provider);
        await ref.read(provider.future);
      } on RemoteFailure {
        // AsyncValue is displayed alongside the last available snapshot.
      }
    }

    Future<bool> confirm({required bool retry}) async =>
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(retry ? l.remoteRetryTitle : l.remoteAccept),
            content: Text(retry ? l.remoteRetryWarning : l.remoteAcceptPrompt),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l.studentUiCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(retry ? l.retry : l.remoteAccept),
              ),
            ],
          ),
        ) ??
        false;

    final feedback = _ActionFeedback(action, controller);
    final hidden =
        result.error is RemoteFailure &&
        ((result.error as RemoteFailure).kind == RemoteFailureKind.notFound ||
            (result.error as RemoteFailure).kind ==
                RemoteFailureKind.forbidden);
    if (work == null || hidden) {
      return RemoteCoursePage(
        title: l.remoteWork,
        child: result.isLoading && work == null
            ? const AppStateView.loading()
            : ListView(
                padding: remotePagePadding(context),
                children: [RemoteLoadError(result.error, refresh), feedback],
              ),
      );
    }
    final subjectName =
        ref.watch(remoteSubjectNamesProvider).value?.names[work.subjectId] ??
        subject;
    final description = work.description?.trim();
    final latest = work.submissions.firstOrNull;
    final send = work.status == AssignmentStatus.returnedForRevision
        ? l.remoteResend
        : l.remoteSend;
    final displayStatus =
        action.phase == RemoteActionPhase.submitted &&
            work.status.canSubmit &&
            !controller.canSubmit(work)
        ? AssignmentStatus.submitted
        : (action.phase == RemoteActionPhase.accepted
              ? AssignmentStatus.accepted
              : work.status);

    return RemoteCoursePage(
      title: l.remoteWork,
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: remotePagePadding(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            StudentGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      work.title.isEmpty ? l.remoteWork : work.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(subjectName),
                    Text(l.remoteWeek(localizedNumber(context, work.week))),
                    if (work.deadline != null)
                      Text(l.remoteDue(remoteDate(context, work.deadline!))),
                    if (work.overdue) Text(l.remoteOverdue),
                    const SizedBox(height: 8),
                    Text(remoteStatus(context, displayStatus)),
                    if (work.latestPoints case final points?)
                      Text(l.remotePoints(localizedNumber(context, points))),
                    if (latest != null ||
                        displayStatus == AssignmentStatus.passedAwaitingStudent)
                      Text(
                        l.remotePassing(
                          localizedNumber(context, work.passingPoints),
                        ),
                      ),
                    if (latest?.comment case final comment?
                        when comment.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        l.remoteComment,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      SelectableText(comment),
                    ],
                    if (displayStatus ==
                        AssignmentStatus.passedAwaitingStudent) ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('remote-accept'),
                        onPressed:
                            result.hasError || !controller.canAccept(work)
                            ? null
                            : () async {
                                final retry = controller
                                    .requiresRetryConfirmation(
                                      work,
                                      accept: true,
                                    );
                                if (!await confirm(retry: retry) ||
                                    !context.mounted) {
                                  return;
                                }
                                await controller.accept(
                                  work,
                                  confirmedRetry: retry,
                                );
                              },
                        child: Text(l.remoteAccept),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            feedback,
            if (result.hasError) RemoteLoadError(result.error, refresh),
            const SizedBox(height: 10),
            RemoteSection(
              title: l.remoteInstructions,
              icon: Icons.description_outlined,
              expanded: true,
              children: [
                if (description != null &&
                    description.isNotEmpty &&
                    description != work.body.trim()) ...[
                  SelectableText(description),
                  if (work.body.trim().isNotEmpty) const SizedBox(height: 8),
                ],
                if (work.body.trim().isNotEmpty ||
                    description == null ||
                    description.isEmpty)
                  RemoteWorkContent(work.body, work.bodyFormat),
              ],
            ),
            if (work.files.isNotEmpty) ...[
              const SizedBox(height: 10),
              RemoteSection(
                title: l.remoteMaterials,
                icon: Icons.folder_open_outlined,
                children: [
                  for (final file in work.files)
                    RemoteAttachmentTile(
                      file,
                      key: file.id == null ? null : ValueKey((false, file.id)),
                    ),
                ],
              ),
            ],
            if (displayStatus.canSubmit &&
                work.canSubmit &&
                !result.hasError) ...[
              const SizedBox(height: 10),
              RemoteSection(
                title: l.remoteAnswer,
                icon: Icons.edit_outlined,
                expanded: true,
                children: [
                  RemoteWorkAnswerForm(
                    id: id,
                    work: work,
                    send: send,
                    confirm: () => confirm(retry: true),
                  ),
                ],
              ),
            ],
            if (work.submissions.isNotEmpty) ...[
              const SizedBox(height: 10),
              RemoteSection(
                title: l.remoteHistory,
                icon: Icons.history,
                children: [
                  for (final attempt in work.submissions)
                    _AttemptTile(
                      key: ValueKey((attempt.attempt, attempt.id)),
                      attempt: attempt,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionFeedback extends StatelessWidget {
  const _ActionFeedback(this.action, this.controller);
  final RemoteWorkState action;
  final RemoteWorkController controller;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (action.phase == RemoteActionPhase.idle) return const SizedBox.shrink();
    final label = switch (action.phase) {
      RemoteActionPhase.idle => '',
      RemoteActionPhase.sending =>
        controller.isAccepting || (action.progress ?? 0) >= 1
            ? l.remoteWaiting
            : l.remoteSending,
      RemoteActionPhase.checking =>
        controller.isAccepting ? l.remoteWaiting : l.remoteChecking,
      RemoteActionPhase.uncertain => l.remoteUncertain,
      RemoteActionPhase.observed => l.remoteObserved,
      RemoteActionPhase.advanced => l.remoteServerAdvanced,
      RemoteActionPhase.submitted => l.remoteSent,
      RemoteActionPhase.accepted => l.remoteWorkAccepted,
      RemoteActionPhase.failed => remoteFailureText(context, action.failure),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(label)),
          if ((action.phase == RemoteActionPhase.uncertain ||
                  action.phase == RemoteActionPhase.observed ||
                  action.phase == RemoteActionPhase.advanced) &&
              action.failure != null)
            Text(remoteFailureText(context, action.failure)),
          if (action.busy)
            LinearProgressIndicator(
              value: (action.progress ?? 0) >= 1 ? null : action.progress,
            ),
          if (action.phase == RemoteActionPhase.sending)
            TextButton(
              onPressed: controller.cancelTransfer,
              child: Text(l.studentUiCancel),
            ),
          if (action.phase == RemoteActionPhase.uncertain)
            OutlinedButton(
              onPressed: controller.checkStatus,
              child: Text(l.remoteCheckStatus),
            ),
        ],
      ),
    );
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile({super.key, required this.attempt});
  final RemoteSubmission attempt;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppExpansionTile(
      key: PageStorageKey(attempt.attempt),
      tilePadding: EdgeInsets.zero,
      expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      title: Text(l.remoteAttempt(localizedNumber(context, attempt.attempt))),
      subtitle: Text(
        [
          if (attempt.submittedAt.isNotEmpty)
            remoteDate(context, attempt.submittedAt),
          if (attempt.late) l.remoteLate,
          if (attempt.points case final points?)
            l.remotePoints(localizedNumber(context, points)),
        ].join(' · '),
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (attempt.text case final text?)
          RemoteWorkContent(text, attempt.format),
        for (final file in attempt.files)
          RemoteAttachmentTile(
            file,
            key: file.id == null ? null : ValueKey((true, file.id)),
            submission: true,
          ),
        if (attempt.comment case final comment?
            when comment.trim().isNotEmpty) ...[
          Text(l.remoteComment),
          SelectableText(comment),
        ],
      ],
    );
  }
}
