import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../domain/teacher_rating_repository.dart';

Widget ratingPage(
  BuildContext context, {
  required String title,
  required List<Widget> children,
  Future<void> Function()? onRefresh,
  bool centerContent = false,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final Widget scroll = centerContent
      ? LayoutBuilder(
          builder: (context, constraints) {
            final clearance = FloatingGlassDock.clearance(context);
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: clearance),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - clearance).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ),
              ),
            );
          },
        )
      : ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            for (final child in children)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: SizedBox(width: double.infinity, child: child),
                  ),
                ),
              ),
          ],
        );
  return Scaffold(
    backgroundColor: dark
        ? Theme.of(context).colorScheme.surface
        : AppColors.background,
    appBar: UniversalAppBar(
      title: Text(title, maxLines: 3, textAlign: TextAlign.center),
      toolbarHeight:
          kToolbarHeight +
          (MediaQuery.textScalerOf(context).scale(16) - 16) * 3,
      onBack: () => Navigator.of(context).maybePop(),
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: onRefresh == null
          ? scroll
          : RefreshIndicator(onRefresh: onRefresh, child: scroll),
    ),
  );
}

Widget ratingSection(BuildContext context, Widget child) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  return StudentGlassCard(
    color: dark
        ? theme.colorScheme.surfaceContainerHigh.withValues(alpha: .85)
        : null,
    borderColor: dark ? theme.colorScheme.outlineVariant : null,
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}

Widget ratingLoading(BuildContext context, {bool compact = true}) =>
    AppStateView.loading(
      title: context.l10n.teacherRatingLoading,
      compact: compact,
    );

String ratingErrorText(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error is RatingFailure ? error.kind : null) {
    RatingFailureKind.noRound ||
    RatingFailureKind.roundClosed => l10n.teacherRatingRoundEnded,
    RatingFailureKind.notEligible => l10n.teacherRatingUnavailable,
    RatingFailureKind.badScores => l10n.teacherRatingCriteriaChanged,
    RatingFailureKind.badId => l10n.teacherRatingSelectionChanged,
    RatingFailureKind.commentNeeded => l10n.teacherRatingCommentRequired,
    RatingFailureKind.notStudent => l10n.teacherRatingStudentOnly,
    RatingFailureKind.gateway => l10n.teacherRatingGateway,
    RatingFailureKind.unauthorized => l10n.profileSessionEnded,
    RatingFailureKind.network => l10n.profileUpdateConnection,
    RatingFailureKind.invalidResponse => l10n.attendanceSummaryInvalid,
    _ => l10n.teacherRatingError,
  };
}
