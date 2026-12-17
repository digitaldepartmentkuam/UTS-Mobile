part of '../profile_detail_screens.dart';

class _CardScaffold extends ConsumerWidget {
  const _CardScaffold({required this.title, required this.builder});

  final String title;
  final List<Widget> Function(
    BuildContext context,
    WidgetRef ref,
    PersonCard card,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(personCardProvider);
    return _ProfileDetailScaffold(
      title: title,
      children: card.when(
        data: (value) => builder(context, ref, value),
        loading: () => const [AppStateView.loading()],
        error: (_, _) => [
          AppStateView(
            icon: Icons.error_outline,
            tone: AppStateTone.error,
            title: context.l10n.studentUiCardLoadFailed,
            actionLabel: context.l10n.studentUiRetry,
            onAction: () => ref.invalidate(personCardProvider),
          ),
        ],
      ),
    );
  }
}

/// Подписи значений справочников на языке интерфейса.
class _Names {
  const _Names(this._lists, this._language);

  factory _Names.of(BuildContext context, WidgetRef ref) => _Names(
    ref.watch(cardListsProvider).value ?? const {},
    cardLanguageCode(context, ref),
  );

  final Map<String, List<RefItem>> _lists;
  final String _language;

  /// Название значения; код, которого нет в справочнике, показывается как есть.
  String? text(String kind, String? code) {
    if (code == null) return null;
    for (final item in _lists[kind] ?? const <RefItem>[]) {
      if (item.code == code) return item.localizedName(_language);
    }
    return code;
  }
}

class _ProfileDetailScaffold extends StatelessWidget {
  const _ProfileDetailScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: UniversalAppBar(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    body: ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        FloatingGlassDock.clearance(context),
      ),
      children: children,
    ),
  );
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.icon,
    required this.title,
    required this.card,
  });

  final IconData icon;
  final String title;
  final PersonCard card;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            _StateBadge(card: card),
          ],
        ),
      ),
    ],
  );
}

/// Состояние проверки текстом (не только цветом): дата проверки или подпись состояния.
class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.card});

  final PersonCard card;

  @override
  Widget build(BuildContext context) {
    final verifiedAt = card.personal.verifiedAt;
    final verified = verifiedAt != null || card.state == 'Verified';
    final waiting = !verified && card.state == 'Waiting';
    final l10n = context.l10n;
    final text = verifiedAt != null
        ? l10n.studentUiVerifiedOn(_dateFormat(context).format(verifiedAt))
        : labelOf(cardStateLabels(l10n), card.state) ?? '';
    final fg = verified
        ? AppColors.success
        : waiting
        ? AppColors.primary
        : AppColors.textMedium;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: verified
            ? AppColors.successContainer
            : waiting
            ? AppColors.primary.withValues(alpha: 0.12)
            : AppColors.subtleSurface,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified
                ? Icons.check_circle_outline_rounded
                : Icons.schedule_rounded,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.text),
    ),
  );
}

class _EditButton extends StatelessWidget {
  const _EditButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.notes});

  final List<CardNote> notes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l10n.studentUiYourNotes),
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _withDividers([
                for (final note in notes.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.text,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          note.closedAt == null
                              ? l10n.studentUiWaitingReply
                              : note.reply == null
                              ? l10n.studentUiClosedNoReply
                              : l10n.studentUiReply(note.reply ?? ''),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

/// Значение, которое сервер отдаёт закрытым (ИИН, номер документа). Показ по запросу, в этом экране.
class _RevealRow extends StatefulWidget {
  const _RevealRow({
    super.key,
    this.icon,
    required this.label,
    required this.masked,
    this.onReveal,
    this.onEdit,
    this.editKey,
  });

  final IconData? icon;
  final String label;
  final String? masked;
  final Future<String> Function()? onReveal;
  final VoidCallback? onEdit;
  final Key? editKey;

  @override
  State<_RevealRow> createState() => _RevealRowState();
}

class _RevealRowState extends State<_RevealRow> with WidgetsBindingObserver {
  String? _full;
  bool _busy = false;
  int _revealRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || (_full == null && !_busy)) return;
    _revealRevision++;
    setState(() {
      _full = null;
      _busy = false;
    });
  }

  Future<void> _toggle() async {
    if (_full != null) {
      setState(() => _full = null);
      return;
    }
    final reveal = widget.onReveal;
    if (reveal == null) return;
    final revision = ++_revealRevision;
    bool current() => revision == _revealRevision;
    setState(() => _busy = true);
    final l10n = context.l10n;
    try {
      final value = await reveal();
      if (mounted && current()) setState(() => _full = value);
    } on PersonCardFailure catch (failure) {
      if (mounted && current()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(cardFailureText(failure, l10n))));
      }
    } catch (_) {
      if (mounted && current()) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.studentUiRevealFailed)));
      }
    } finally {
      if (mounted && current()) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _full ?? widget.masked;
    final canToggle = widget.onReveal != null && widget.masked != null;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (widget.icon case final icon?) ...[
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
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  shown ?? '—',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: shown == null
                        ? AppColors.textDisabled
                        : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          if (widget.onEdit != null)
            IconButton(
              key: widget.editKey,
              tooltip: l10n.studentUiEdit,
              onPressed: widget.onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
          if (canToggle)
            IconButton(
              tooltip: _full == null ? l10n.studentUiShow : l10n.studentUiHide,
              onPressed: _busy ? null : _toggle,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _full == null
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────────── сообщения и диалоги ─────────────────────────────

void _showReportDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (_) => const _ReportErrorDialog(),
  );
}

Future<String> Function() _revealer(WidgetRef ref, String field) {
  final notifier = ref.read(personCardProvider.notifier);
  return () => notifier.reveal(field);
}
