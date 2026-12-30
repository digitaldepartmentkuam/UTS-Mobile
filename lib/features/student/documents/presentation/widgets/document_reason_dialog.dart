// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';

/// Подтверждение с причиной. `null` — передумал, пустая строка — без причины.
Future<String?> askDocumentReason(
  BuildContext context, {
  required String title,
  required String action,
  required bool reasonRequired,
}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(
    title: title,
    action: action,
    reasonRequired: reasonRequired,
  ),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.action,
    required this.reasonRequired,
  });

  final String title;
  final String action;
  final bool reasonRequired;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  static const _min = 3;
  static const _max = 1000;
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _reason.text.trim();
    if (text.length < _min && (widget.reasonRequired || text.isNotEmpty)) {
      setState(
        () => _error = context.l10n.documentsReasonLength(
          localizedNumber(context, _min),
          localizedNumber(context, _max),
        ),
      );
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: TextField(
        key: const Key('documents-dialog-reason'),
        controller: _reason,
        minLines: 2,
        maxLines: 5,
        maxLength: _max,
        decoration: InputDecoration(
          labelText: widget.reasonRequired
              ? l.documentsReasonLabel
              : l.documentsWithdrawReason,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.studentUiCancel),
        ),
        TextButton(
          key: const Key('documents-dialog-confirm'),
          onPressed: _confirm,
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: Text(widget.action),
        ),
      ],
    );
  }
}
