import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../application/teacher_rating_controller.dart';
import '../domain/teacher_rating_repository.dart';
import '../domain/teacher_ratings.dart';
import 'teacher_rating_form.dart';
import 'teacher_rating_widgets.dart';

class TeacherRatingScreen extends ConsumerStatefulWidget {
  const TeacherRatingScreen({super.key});

  @override
  ConsumerState<TeacherRatingScreen> createState() =>
      _TeacherRatingScreenState();
}

class _TeacherRatingScreenState extends ConsumerState<TeacherRatingScreen> {
  RatingFilter _filter = RatingFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ratings = ref.watch(teacherRatingsProvider);
    final refresh = ref.read(teacherRatingsProvider.notifier).refresh;
    return ratingPage(
      context,
      title: l10n.teacherRatingTitle,
      onRefresh: refresh,
      centerContent: ratings.asData?.value.round == null,
      children: ratings.when(
        skipLoadingOnRefresh: false,
        loading: () => [ratingLoading(context, compact: false)],
        error: (error, _) {
          final kind = error is RatingFailure ? error.kind : null;
          final gateway = kind == RatingFailureKind.gateway;
          return [
            AppStateView(
              compact: false,
              tone: gateway ? AppStateTone.neutral : AppStateTone.error,
              icon: switch (kind) {
                RatingFailureKind.gateway ||
                RatingFailureKind.notStudent ||
                RatingFailureKind.unauthorized => Icons.lock_outline,
                RatingFailureKind.network => Icons.cloud_off_outlined,
                _ => Icons.error_outline,
              },
              title: gateway
                  ? l10n.teacherRatingUnavailable
                  : ratingErrorText(context, error),
              description: gateway ? l10n.teacherRatingGateway : null,
              actionLabel: l10n.retry,
              actionIcon: Icons.refresh,
              onAction: refresh,
            ),
          ];
        },
        data: _content,
      ),
    );
  }

  List<Widget> _content(TeacherRatings ratings) {
    final l10n = context.l10n;
    final round = ratings.round;
    if (round == null) {
      final next = ratings.next;
      return [
        AppStateView(
          compact: false,
          icon: Icons.event_busy_outlined,
          title: l10n.teacherRatingNoRound,
          description: next?.title,
          details: next == null
              ? null
              : Text(
                  l10n.teacherRatingOpensOn(
                    localizedDate(context, next.opensOn) ?? next.opensOn,
                  ),
                ),
        ),
      ];
    }
    final progress = l10n.teacherRatingProgress(
      localizedNumber(context, ratings.rated),
      localizedNumber(context, ratings.total),
    );
    final visible = ratings.filtered(_filter);
    return [
      ratingSection(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.fact_check_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(round.title, style: _heading(context))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.teacherRatingClosesOn(
                      localizedDate(context, round.closesOn) ?? round.closesOn,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(progress, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: ratings.total == 0
                  ? 0
                  : (ratings.rated / ratings.total).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
              color: AppColors.primary,
              backgroundColor: AppColors.primaryContainer,
              semanticsLabel: progress,
            ),
          ],
        ),
      ),
      if (ratings.total == 0)
        AppStateView(
          icon: Icons.inbox_outlined,
          title: ratings.pairs.isEmpty
              ? l10n.teacherRatingNoPairs
              : l10n.teacherRatingNoAvailablePairs,
        )
      else if (ratings.rated == ratings.total)
        AppStateView(
          icon: Icons.check_circle_outline,
          tone: AppStateTone.success,
          title: l10n.teacherRatingAllSent,
        ),
      if (ratings.pairs.isNotEmpty)
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (value, label) in [
              (RatingFilter.all, l10n.teacherRatingAll),
              (RatingFilter.unrated, l10n.teacherRatingUnrated),
              (RatingFilter.rated, l10n.teacherRatingRated),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _filter == value,
                showCheckmark: false,
                backgroundColor: AppColors.glassSurface,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: _filter == value
                      ? AppColors.onPrimary
                      : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
                shape: const StadiumBorder(),
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                onSelected: (_) => setState(() => _filter = value),
              ),
          ],
        ),
      if (visible.isEmpty &&
          ratings.pairs.isNotEmpty &&
          !(ratings.total == 0 && _filter == RatingFilter.unrated))
        AppStateView(
          icon: Icons.search_off_outlined,
          title: l10n.teacherRatingNoMatches,
        ),
      for (final pair in visible)
        ratingSection(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  RatingTeacherAvatar(name: pair.teacherName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Tooltip(
                          message: pair.teacherName,
                          excludeFromSemantics: true,
                          child: Text(
                            pair.teacherName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _heading(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pair.subjectName,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.teacherRatingAttendance(
                        localizedNumber(context, pair.attended),
                        localizedNumber(context, pair.held),
                      ),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(color: AppColors.divider),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      !pair.canRate
                          ? l10n.teacherRatingUnavailable
                          : pair.mine == null
                          ? l10n.teacherRatingPending
                          : l10n.teacherRatingRated,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: !pair.canRate
                            ? AppColors.textMuted
                            : pair.mine == null
                            ? AppColors.warningText
                            : AppColors.success,
                      ),
                    ),
                  ),
                  if (pair.canRate)
                    Flexible(
                      child: TextButton(
                        onPressed: () => _openForm(round, pair),
                        child: Text(
                          pair.mine == null
                              ? l10n.teacherRatingAction
                              : l10n.teacherRatingEdit,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _openForm(RatingRound round, RatingPair pair) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TeacherRatingForm(round: round, pair: pair),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.teacherRatingSaved)));
    }
  }
}

TextStyle? _heading(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w700);
