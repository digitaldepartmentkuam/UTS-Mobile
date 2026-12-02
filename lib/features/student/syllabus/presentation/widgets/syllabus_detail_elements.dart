part of '../syllabus_details_screen.dart';

const _syllabusSubcardSurface = Color(0xFFF6F6F4);
const _syllabusBodyText = Color(0xE6111111);
const _syllabusSubcardText = Color(0xA6111111);
const _assessmentTrack = Color(0x151F6E77);

class _MiniHeading extends StatelessWidget {
  const _MiniHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: AppColors.textMuted,
      ),
    ),
  );
}

/// Ссылка с безопасной обработкой: открывается только http/https, иначе показана как текст.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, required this.url});

  final String title;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final uri = safeWebUri(url);
    final color = uri == null ? AppColors.textMedium : AppColors.primary;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            uri == null ? Icons.link_off_rounded : Icons.open_in_new_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (uri == null && url != null)
                  Text(
                    url!,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: uri == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openLink(context, uri),
              child: content,
            ),
    );
  }
}

Future<void> _openLink(BuildContext context, Uri uri) async {
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) throw StateError('launchUrl returned false');
  } catch (error, stackTrace) {
    debugPrint('SYLLABUS link open failed: ${error.runtimeType}');
    debugPrintStack(stackTrace: stackTrace, label: 'SYLLABUS link');
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.studentUiLinkFailed)));
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.failure, required this.onRetry});

  final SyllabusFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.menu_book_outlined,
            size: 44,
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          Text(
            _failureMessage(context, failure),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(context.l10n.studentUiRetry),
          ),
        ],
      ),
    ),
  );
}

String _failureMessage(BuildContext context, SyllabusFailure failure) {
  final l10n = context.l10n;
  return switch (failure.kind) {
    SyllabusFailureKind.unauthorized => l10n.studentUiSyllabusExpired,
    SyllabusFailureKind.forbidden => l10n.studentUiSyllabusForbidden,
    SyllabusFailureKind.notFound => l10n.studentUiSyllabusNotFound,
    SyllabusFailureKind.server => l10n.studentUiServerUnavailable,
    SyllabusFailureKind.rejected =>
      failure.serverMessage ?? l10n.studentUiRequestRejected,
    SyllabusFailureKind.network => l10n.studentUiNoInternet,
    SyllabusFailureKind.timeout => l10n.studentUiRequestTimeout,
    SyllabusFailureKind.cancelled => l10n.studentUiRequestCancelled,
    SyllabusFailureKind.invalidResponse => l10n.studentUiInvalidResponse,
    SyllabusFailureKind.unknown => l10n.studentUiSyllabusLoadFailed,
  };
}

class _FactGrid extends StatelessWidget {
  const _FactGrid({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 420 ? 3 : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items
                .map(
                  (item) => SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _syllabusSubcardSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _TextFieldBlock extends StatelessWidget {
  const _TextFieldBlock({required this.title, required this.text});
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final value = displaySyllabusText(text);
    if (value == null) return const SizedBox.shrink();
    final preview = value.replaceAll(RegExp(r'\s+'), ' ');
    return _GlassTile(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white.withValues(alpha: .50),
      borderRadius: BorderRadius.circular(14),
      borderColor: AppColors.subtleSurface,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        subtitle: Text(
          preview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        children: [
          SelectableText(
            value,
            style: const TextStyle(
              fontSize: 13,
              height: 1.52,
              color: _syllabusBodyText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubCard extends StatelessWidget {
  const _SubCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.child,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: .85)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: _syllabusSubcardText,
                  ),
                ),
              ],
              if (child != null) ...[const SizedBox(height: 8), child!],
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _assessmentTile(BuildContext context, SyllabusAssessment assessment) {
  final weight = assessment.weight;
  final name = assessment.typeName ?? context.l10n.studentUiAssessment;
  return _SubCard(
    title: weight == null
        ? name
        : '$name · ${localizedNumber(context, weight)}%',
    subtitle: assessment.description ?? '',
    icon: Icons.pie_chart_outline_rounded,
    child: weight == null
        ? null
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (weight / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: _assessmentTrack,
              color: AppColors.primary,
            ),
          ),
  );
}

/// Список или пустое состояние для раздела.
Widget _listOrEmpty<T>(List<T> items, Widget Function(T item) itemBuilder) {
  if (items.isEmpty) return const _EmptyText();
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final item in items) itemBuilder(item)],
  );
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Text(
      context.l10n.studentUiSectionEmpty,
      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
    ),
  );
}

String? _weekLabel(BuildContext context, int? from, int? to) {
  if (from == null) return null;
  final l10n = context.l10n;
  if (to != null && to != from) {
    return l10n.studentUiWeekRange(
      localizedNumber(context, from),
      localizedNumber(context, to),
    );
  }
  return l10n.studentUiWeekNumber(localizedNumber(context, from));
}

String _hours(BuildContext context, double value) =>
    context.l10n.studentUiHourValue(localizedNumber(context, value));

String? _deliveryLabel(BuildContext context, int? code) {
  final l10n = context.l10n;
  return switch (code) {
    0 => l10n.studentUiInPerson,
    1 => l10n.studentUiRemote,
    2 => l10n.studentUiBlended,
    _ => null,
  };
}

String? _statusLabel(BuildContext context, int? code) {
  final l10n = context.l10n;
  return switch (code) {
    0 => l10n.studentUiDraft,
    1 => l10n.studentUiUnderReview,
    2 => l10n.studentUiApproved,
    3 => l10n.studentUiReturned,
    4 => l10n.studentUiArchived,
    _ => null,
  };
}

String _literatureTypeLabel(BuildContext context, int? type) {
  final l10n = context.l10n;
  return switch (type) {
    0 => l10n.studentUiRequiredReading,
    1 => l10n.studentUiFurtherReading,
    2 => l10n.studentUiElectronicResource,
    _ => l10n.studentUiLiterature,
  };
}
