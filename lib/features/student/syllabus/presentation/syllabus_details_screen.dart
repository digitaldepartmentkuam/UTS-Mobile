import 'syllabus_labels.dart';

import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';

import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_formatters.dart';

import 'package:flutter_application_1/features/student/syllabus/presentation/widgets/study_hours_strip.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/shared/academic_localizations.dart';
import 'package:flutter_application_1/features/student/syllabus/application/syllabus_providers.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_enrollment_view.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_failure.dart';
import 'package:flutter_application_1/features/student/syllabus/domain/syllabus_models.dart';
import 'package:flutter_application_1/features/student/syllabus/presentation/syllabus_material_screen.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/l10n/localized_formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

part 'widgets/syllabus_content.dart';
part 'widgets/syllabus_document_header.dart';
part 'widgets/syllabus_section_layout.dart';
part 'widgets/syllabus_information.dart';
part 'widgets/syllabus_topics.dart';
part 'widgets/syllabus_detail_elements.dart';

class SyllabusDetailsScreen extends ConsumerWidget {
  const SyllabusDetailsScreen({
    required this.syllabusId,
    required this.subject,
    this.enrollmentTypeId,
    super.key,
  });

  final String syllabusId;
  final String subject;
  final String? enrollmentTypeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syllabusDetailsProvider(syllabusId));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: state.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => _ErrorState(
          failure: error is SyllabusFailure
              ? error
              : const SyllabusFailure(SyllabusFailureKind.unknown),
          onRetry: () => ref.invalidate(syllabusDetailsProvider(syllabusId)),
        ),
        data: (details) => _SyllabusContent(
          subject: subject,
          syllabus: details,
          view: SyllabusEnrollmentView.resolved(details, enrollmentTypeId),
        ),
      ),
    );
  }
}
