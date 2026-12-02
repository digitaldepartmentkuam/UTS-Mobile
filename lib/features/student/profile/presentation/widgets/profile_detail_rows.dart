part of '../profile_detail_screens.dart';

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.emptyLabel = '—',
    this.highlightEmpty = false,
    this.onEdit,
    this.editKey,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String emptyLabel;
  final bool highlightEmpty;
  final VoidCallback? onEdit;
  final Key? editKey;

  @override
  Widget build(BuildContext context) {
    final text = _nonEmpty(value);
    final isMissing = text == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0x88111111),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text ?? emptyLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isMissing && highlightEmpty
                        ? const Color(0xFFD97706)
                        : isMissing
                        ? const Color(0x70111111)
                        : const Color(0xFF111111),
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              key: editKey,
              tooltip: context.l10n.studentUiEdit,
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emptyLabel = '—',
    this.highlightEmpty = false,
  });

  final String label;
  final String? value;
  final String emptyLabel;
  final bool highlightEmpty;

  @override
  Widget build(BuildContext context) {
    final text = _nonEmpty(value);
    final isMissing = text == null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0x88111111),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text ?? emptyLabel,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isMissing && highlightEmpty
                  ? const Color(0xFFD97706)
                  : isMissing
                  ? const Color(0x70111111)
                  : const Color(0xFF111111),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailDivider extends StatelessWidget {
  const _DetailDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: Color(0x10111111));
}

List<Widget> _withDividers(List<Widget> rows) {
  final result = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    if (i > 0) result.add(const _DetailDivider());
    result.add(rows[i]);
  }
  return result;
}

String? _formatDate(BuildContext context, DateTime? date) =>
    date == null ? null : _dateFormat(context).format(date);

/// Непустые части через [sep]; ничего не осталось — null.
String? _joinParts(List<String?> parts, {String sep = ', '}) {
  final values = parts
      .map((part) => _nonEmpty(part))
      .whereType<String>()
      .toList();
  return values.isEmpty ? null : values.join(sep);
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
