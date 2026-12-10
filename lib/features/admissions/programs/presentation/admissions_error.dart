import 'package:flutter/widgets.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

/// Page text for any failed applicant API call.
String applicantServerError(BuildContext context) =>
    AppLocalizations.of(context)!.applicantServerError;

class ApplicantServerErrorText extends StatelessWidget {
  const ApplicantServerErrorText({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(applicantServerError(context), textAlign: TextAlign.center);
  }
}
