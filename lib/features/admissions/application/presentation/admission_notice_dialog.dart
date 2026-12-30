import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../domain/admissions_draft.dart';

/// Why a new programme cannot be chosen for submission.
({String title, String message})? admissionApplyBlock(
  AppLocalizations l,
  AdmissionsDraft draft,
) {
  if (draft.editable) return null;
  if (draft.hasSubmittedApplication) {
    return (
      title: l.admissionAlreadyCreatedTitle,
      message: l.admissionAlreadyCreatedBody,
    );
  }
  if (draft.pending != null) {
    return (title: l.admissionSendApplication, message: l.admissionPending);
  }
  return (title: l.admissionRejected, message: l.admissionRejectedBody);
}

Future<void> showAdmissionNoticeDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  final close = AppLocalizations.of(context)!.admissionDraftClose;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(close)),
      ],
    ),
  );
}
