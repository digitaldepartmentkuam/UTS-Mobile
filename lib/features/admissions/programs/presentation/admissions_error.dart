import 'package:flutter/widgets.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';

/// Page text for any failed applicant API call.
String applicantServerError(BuildContext context) =>
    AppLocalizations.of(context)!.applicantServerError;
