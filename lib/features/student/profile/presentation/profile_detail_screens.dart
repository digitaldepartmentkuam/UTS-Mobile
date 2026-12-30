import '../domain/person_card_repository.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/auth/domain/auth_repository.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card_failure.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_card_forms.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_edit_forms.dart';
import 'package:flutter_application_1/features/student/profile/presentation/profile_labels.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// Части одной библиотеки сохраняют приватность общих форм и прежние route API.
part 'widgets/profile_identity_notice.dart';
part 'screens/profile_personal_screen.dart';
part 'widgets/profile_identity_fields.dart';
part 'screens/profile_document_screen.dart';
part 'screens/profile_contacts_screen.dart';
part 'screens/profile_study_screen.dart';
part 'widgets/profile_detail_sections.dart';
part 'dialogs/profile_account_dialogs.dart';
part 'widgets/profile_contact_fields.dart';
part 'dialogs/profile_field_dialogs.dart';
part 'widgets/profile_detail_rows.dart';
