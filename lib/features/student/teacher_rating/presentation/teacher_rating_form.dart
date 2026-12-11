import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../application/teacher_rating_controller.dart';
import '../domain/teacher_rating_repository.dart';
import '../domain/teacher_ratings.dart';
import 'teacher_rating_widgets.dart';

class TeacherRatingForm extends ConsumerStatefulWidget {
  const TeacherRatingForm({super.key, required this.round, required this.pair});

  final RatingRound round;
  final RatingPair pair;

  @override
  ConsumerState<TeacherRatingForm> createState() => _TeacherRatingFormState();
}

class _TeacherRatingFormState extends ConsumerState<TeacherRatingForm> {
  late final Map<String, int> _scores = {...?widget.pair.mine?.scores};
  late final _comment = TextEditingController(text: widget.pair.mine?.comment);
  late final int _generation;
  bool _saving = false;
  bool _missingScores = false;
  bool _commentError = false;
  RatingFailure? _error;

  @override
  void initState() {
    super.initState();
    _generation = ref.read(sessionCoordinatorProvider).generation;
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  bool _validScore(int? score) => score != null && score >= 1 && score <= 5;

  Future<void> _save(TeacherRatings ratings) async {
    if (_saving) return;
    final comment = _comment.text.trim();
    setState(() {
      _error = null;
      _missingScores = ratings.criteria.any(
        (item) => !_validScore(_scores[item.id]),
      );
      _commentError = ratings.requiresComment(_scores) && comment.isEmpty;
      _saving = !_missingScores && !_commentError;
    });
    if (!_saving) return;
    try {
      final saved = await ref
          .read(teacherRatingsProvider.notifier)
          .save(
            RatingSubmission(
              roundId: widget.round.id,
              pairId: widget.pair.id,
              scores: {
                for (final item in ratings.criteria) item.id: _scores[item.id]!,
              },
              comment: comment.isEmpty ? null : comment,
            ),
          );
      if (saved && mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } on RatingFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _commentError = error.kind == RatingFailureKind.commentNeeded;
        _error = _commentError ? null : error;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = ref.watch(teacherRatingsProvider);
    final ratings = current.asData?.value;
    final sameSession = ref
        .watch(sessionCoordinatorProvider)
        .isCurrent(_generation);
    final pair = sameSession && ratings?.round?.id == widget.round.id
        ? ratings?.pairById(widget.pair.id)
        : null;
    final failure = _error;
    return ratingPage(
      context,
      title: widget.pair.mine == null
          ? l10n.teacherRatingAction
          : l10n.teacherRatingEdit,
      children: [
        if (sameSession)
          ratingSection(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pair?.teacherName ?? widget.pair.teacherName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(pair?.subjectName ?? widget.pair.subjectName),
              ],
            ),
          ),
        if (failure != null && sameSession)
          AppStateView(
            icon: Icons.error_outline,
            tone: AppStateTone.error,
            title: ratingErrorText(context, failure),
          ),
        if (!sameSession)
          AppStateView(
            icon: Icons.lock_outline,
            title: l10n.profileSessionEnded,
          )
        else if (current.isLoading)
          ratingLoading(context)
        else if (current.hasError)
          AppStateView(
            icon: Icons.error_outline,
            tone: AppStateTone.error,
            title: ratingErrorText(context, current.error!),
            actionLabel: l10n.retry,
            onAction: _saving
                ? null
                : ref.read(teacherRatingsProvider.notifier).refresh,
          )
        else if (pair?.canRate != true ||
            ratings == null ||
            ratings.criteria.isEmpty)
          AppStateView(
            icon: Icons.lock_outline,
            title: l10n.teacherRatingUnavailable,
          )
        else ...[
          for (final criterion in ratings.criteria)
            ratingSection(context, _criterion(criterion)),
          if (_missingScores &&
              ratings.criteria.any((item) => !_validScore(_scores[item.id])))
            Text(
              l10n.teacherRatingAllScores,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ratingSection(
            context,
            TextField(
              controller: _comment,
              enabled: !_saving,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (_commentError && value.trim().isNotEmpty) {
                  setState(() => _commentError = false);
                }
              },
              decoration: InputDecoration(
                labelText: l10n.teacherRatingComment,
                helperText: !_commentError && ratings.requiresComment(_scores)
                    ? l10n.teacherRatingCommentRequired
                    : null,
                helperMaxLines: 3,
                errorText: _commentError
                    ? l10n.teacherRatingCommentRequired
                    : null,
                errorMaxLines: 3,
              ),
            ),
          ),
          FilledButton(
            onPressed: _saving ? null : () => _save(ratings),
            child: Text(
              _saving ? l10n.teacherRatingSaving : l10n.studentUiSave,
            ),
          ),
        ],
      ],
    );
  }

  Widget _criterion(RatingCriterion criterion) {
    final title = criterion.title(Localizations.localeOf(context).languageCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (var score = 1; score <= 5; score++)
              Semantics(
                label: context.l10n.teacherRatingScore(title, score),
                child: ChoiceChip(
                  key: ValueKey((criterion.id, score)),
                  label: Text('$score'),
                  showCheckmark: false,
                  selected: _scores[criterion.id] == score,
                  onSelected: _saving
                      ? null
                      : (_) => setState(() {
                          _scores[criterion.id] = score;
                        }),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
