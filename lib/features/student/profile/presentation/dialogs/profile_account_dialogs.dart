part of '../profile_detail_screens.dart';

class _ReportErrorDialog extends ConsumerStatefulWidget {
  const _ReportErrorDialog();

  @override
  ConsumerState<_ReportErrorDialog> createState() => _ReportErrorDialogState();
}

class _ReportErrorDialogState extends ConsumerState<_ReportErrorDialog> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.length < 5) {
      setState(() => _error = context.l10n.studentUiDescribeError);
      return;
    }
    if (text.length > 1000) {
      setState(() => _error = context.l10n.studentUiMaxNoteLength);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final notifier = ref.read(personCardProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await notifier.writeNote(text);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.studentUiNoteSent)),
      );
      return;
    }
    setState(() {
      _sending = false;
      _error = cardFailureText(failure, context.l10n);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _CenteredProfileDialog(
      icon: Icons.flag_outlined,
      title: l10n.studentUiReportError,
      subtitle: l10n.studentUiNoteHint,
      saving: _sending,
      confirmLabel: l10n.studentUiSend,
      onConfirm: _send,
      content: TextField(
        controller: _controller,
        maxLines: 3,
        enabled: !_sending,
        decoration: InputDecoration(
          hintText: l10n.studentUiNoteExample,
          errorText: _error,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

Future<void> _showDormitoryDialog(
  BuildContext context,
  WidgetRef ref,
  String? current,
) async {
  final l10n = context.l10n;
  final notifier = ref.read(personCardProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  var selected = current == 'Provided' ? null : current;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.studentUiDormitory),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.studentUiDormitoryQuestion),
              const SizedBox(height: 8),
              for (final option in <(String?, String)>[
                (null, l10n.studentUiUnspecified),
                ('Needed', l10n.studentUiNeeded),
                ('NotNeeded', l10n.studentUiNotNeeded),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option.$2),
                  trailing: selected == option.$1
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () => setDialogState(() => selected = option.$1),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.studentUiCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.studentUiSave),
            ),
          ],
        );
      },
    ),
  );
  if (confirmed != true) return;
  final failure = await notifier.saveDormitory(selected);
  if (failure != null) {
    messenger.showSnackBar(
      SnackBar(content: Text(cardFailureText(failure, l10n))),
    );
  }
}

/// Центрированное модальное окно редактирования логина.
Future<void> showUsernameEditDialog(
  BuildContext context,
  WidgetRef ref, {
  required String currentUsername,
}) => showDialog<void>(
  context: context,
  builder: (_) {
    final l10n = context.l10n;
    return _FieldEditDialog(
      icon: Icons.alternate_email_rounded,
      title: l10n.studentUiEditUsername,
      subtitle: l10n.studentUiUsernameHint,
      fieldLabel: l10n.studentUiUsername,
      initialValue: currentUsername,
      validator: (value) {
        final trimmed = value.trim();
        final l10n = context.l10n;
        if (trimmed.length < 4) return l10n.studentUiUsernameShort;
        if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(trimmed)) {
          return l10n.studentUiUsernameInvalid;
        }
        return null;
      },
      onSave: (value) async {
        final l10n = context.l10n;
        final trimmed = value.trim();
        if (trimmed == currentUsername.trim()) return null;
        final result = await ref
            .read(authStateProvider.notifier)
            .updateProfile(AuthProfileUpdate(username: trimmed));
        if (result.isSaved) return null;
        return switch (result.issue) {
          AuthProfileUpdateIssue.usernameTaken => l10n.studentUiUsernameTaken,
          AuthProfileUpdateIssue.timeout => l10n.studentUiTimeout,
          AuthProfileUpdateIssue.connection => l10n.studentUiConnection,
          _ => l10n.studentUiSaveUsernameFailed,
        };
      },
    );
  },
);
