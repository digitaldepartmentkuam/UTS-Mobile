import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../../../../shared/widgets/floating_glass_dock.dart';
import '../../application/remote_courses_providers.dart';
import '../../application/remote_work_controller.dart';
import '../../domain/remote_course.dart';
import '../../domain/remote_courses_repository.dart';
import '../remote_course_formatters.dart';
import 'remote_course_layout.dart';
import 'remote_work_content.dart';

class RemoteWorkAnswerForm extends ConsumerStatefulWidget {
  const RemoteWorkAnswerForm({
    super.key,
    required this.id,
    required this.work,
    required this.send,
    required this.confirm,
    this.pickFiles = openFiles,
  });
  final String id;
  final RemoteWork work;
  final String send;
  final Future<bool> Function() confirm;
  final Future<List<XFile>> Function() pickFiles;

  @override
  ConsumerState<RemoteWorkAnswerForm> createState() =>
      _RemoteWorkAnswerFormState();
}

class _RemoteWorkAnswerFormState extends ConsumerState<RemoteWorkAnswerForm> {
  late final TextEditingController _text;
  bool _preview = false;
  bool _picking = false;
  bool _invalidFiles = false;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: ref.read(remoteWorkControllerProvider(widget.id)).text,
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _chooseFiles(RemoteUploadRules rules) async {
    if (_picking) return;
    final repository = ref.read(remoteCoursesRepositoryProvider);
    setState(() {
      _picking = true;
      _invalidFiles = false;
    });
    try {
      // iOS type filters require UTIs. Validate the runtime extension
      // allowlist after selection on both platforms.
      final picked = await widget.pickFiles();
      if (picked.isEmpty) return;
      final files = mounted && repository.isCurrent
          ? ref.read(remoteWorkControllerProvider(widget.id)).files.toList()
          : <RemoteUpload>[];
      var invalid = false;
      for (final item in picked) {
        try {
          final path = await repository.keepPickerCopy(item.path);
          if (!mounted || !repository.isCurrent) continue;
          final file = File(path);
          final bytes = await file.length();
          if (files.length >= rules.maxFiles ||
              !rules.allows(item.name, bytes)) {
            invalid = true;
            continue;
          }
          files.add(
            RemoteUpload(
              name: item.name,
              bytes: bytes,
              length: file.length,
              openRead: () => file.openRead(),
              mimeType: item.mimeType,
            ),
          );
        } on Exception {
          invalid = true;
        }
      }
      if (mounted && repository.isCurrent) {
        setState(() => _invalidFiles = invalid);
        ref
            .read(remoteWorkControllerProvider(widget.id).notifier)
            .replaceFiles(files);
      }
    } on Object {
      if (mounted && repository.isCurrent) setState(() => _invalidFiles = true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final snapshot = ref.watch(remoteWorkControllerProvider(widget.id));
    ref.listen(remoteWorkControllerProvider(widget.id), (_, current) {
      if (current.text != _text.text) _text.text = current.text;
    });
    final controller = ref.read(
      remoteWorkControllerProvider(widget.id).notifier,
    );
    final work = widget.work;
    final rulesState = work.answerKind.showsFiles
        ? ref.watch(remoteUploadRulesProvider)
        : null;
    final rules = rulesState?.value;
    final format =
        snapshot.format ??
        (work.expectedFormat == null ||
                work.expectedFormat == WorkTextFormat.unknown
            ? WorkTextFormat.plain
            : work.expectedFormat!);
    final enabled = !snapshot.busy && !_picking;
    final valid =
        work.answerKind.accepts(
          hasText: snapshot.text.trim().isNotEmpty,
          hasFiles: snapshot.files.isNotEmpty,
        ) &&
        (snapshot.files.isEmpty || rules != null);
    final hint = switch (work.answerKind) {
      AnswerKind.file => l.remoteNeedsFile,
      AnswerKind.text => l.remoteNeedsText,
      AnswerKind.textOrFile => l.remoteNeedsEither,
      AnswerKind.unknown => l.remoteUnknownStatus,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(hint, style: secondary),
        if (work.answerKind.showsText) ...[
          const SizedBox(height: 16),
          TextField(
            key: const Key('remote-answer-text'),
            controller: _text,
            enabled: enabled,
            onChanged: controller.editText,
            minLines: 3,
            maxLines: 7,
            scrollPadding: EdgeInsets.only(
              bottom: FloatingGlassDock.clearance(context),
            ),
            decoration: InputDecoration(
              labelText: l.remoteAnswerText,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<WorkTextFormat>(
            isExpanded: true,
            initialValue: format,
            decoration: InputDecoration(labelText: l.remoteAnswerFormat),
            items: [
              for (final value in WorkTextFormat.values)
                if (value != WorkTextFormat.unknown)
                  DropdownMenuItem(
                    value: value,
                    child: Text(remoteFormatName(context, value)),
                  ),
            ],
            onChanged: enabled
                ? (value) {
                    if (value != null) controller.editFormat(value);
                  }
                : null,
          ),
          if (snapshot.text.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => _preview = !_preview),
                icon: Icon(
                  _preview
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                label: Text(l.remotePreview),
              ),
            ),
          ],
          if (_preview) ...[
            const SizedBox(height: 16),
            RemoteWorkContent(snapshot.text, format),
          ],
        ],
        if (work.answerKind.showsFiles) ...[
          const SizedBox(height: 16),
          if (rulesState?.isLoading ?? false)
            remoteProgressBar(color: remoteAccent(context)),
          if (rulesState?.hasError ?? false) ...[
            Text(remoteFailureText(context, rulesState?.error)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => ref.invalidate(remoteUploadRulesProvider),
                child: Text(l.retry),
              ),
            ),
          ],
          if (rules != null)
            Text(
              l.remoteUploadRules(
                localizedNumber(context, rules.maxFiles),
                localizedNumber(context, rules.maxFileMB),
                rules.extensions.toList().join(', '),
              ),
              style: secondary,
            ),
          for (var index = 0; index < snapshot.files.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.insert_drive_file_outlined,
                    color: remoteAccent(context),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          snapshot.files[index].name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          remoteFileSize(context, snapshot.files[index].bytes),
                          style: secondary,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.remoteRemoveFile,
                    onPressed: !enabled
                        ? null
                        : () {
                            final updated = snapshot.files.toList()
                              ..removeAt(index);
                            controller.replaceFiles(updated);
                            setState(() => _invalidFiles = false);
                          },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          if (_invalidFiles) Text(l.remoteFileRejected),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const Key('remote-choose-files'),
              onPressed:
                  enabled &&
                      rules != null &&
                      snapshot.files.length < rules.maxFiles
                  ? () => _chooseFiles(rules)
                  : null,
              icon: const Icon(Icons.attach_file),
              label: Text(l.remoteChooseFiles),
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('remote-submit'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: enabled && valid && controller.canSubmit(work)
              ? () async {
                  final retry = controller.requiresRetryConfirmation(work);
                  if (retry && !await widget.confirm()) return;
                  if (!context.mounted) return;
                  FocusScope.of(context).unfocus();
                  await controller.submit(work, rules, confirmedRetry: retry);
                }
              : null,
          child: Text(widget.send),
        ),
      ],
    );
  }
}
