import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/admissions_draft_providers.dart';
import '../domain/admissions_draft.dart';
import 'personal_card_labels.dart';
import '../../account/presentation/activation_screen.dart';

import 'package:flutter/services.dart';

String admissionStatusLabel(AppLocalizations l, String status) =>
    switch (status) {
      'submitted' => l.admissionSubmitted,
      'rejected' => l.admissionRejected,
      'accepted' => l.admissionAccepted,
      'awaiting_contact' => l.admissionAccepted,
      'enrolled' => switch (l.localeName) {
        'kk' => 'Оқуға қабылданды',
        'en' => 'Enrolled',
        _ => 'Зачислен',
      },
      _ => status,
    };

enum AdmissionVisualTone { success, waiting, rejected }

AdmissionVisualTone admissionVisualTone(String status) => switch (status) {
  'rejected' => AdmissionVisualTone.rejected,
  'submitted' => AdmissionVisualTone.waiting,
  'accepted' || 'awaiting_contact' || 'enrolled' => AdmissionVisualTone.success,
  _ => AdmissionVisualTone.waiting,
};

IconData admissionStatusIcon(String status) =>
    switch (admissionVisualTone(status)) {
      AdmissionVisualTone.rejected => Icons.close_rounded,
      AdmissionVisualTone.waiting => Icons.schedule_outlined,
      AdmissionVisualTone.success => Icons.check_circle_outline_rounded,
    };

Color admissionStatusAccent(AdmissionVisualTone tone) => switch (tone) {
  AdmissionVisualTone.rejected => AppColors.error,
  AdmissionVisualTone.waiting => AppColors.warning,
  AdmissionVisualTone.success => AppColors.success,
};

Color admissionStatusContainer(AdmissionVisualTone tone) => switch (tone) {
  AdmissionVisualTone.rejected => AppColors.errorContainer,
  AdmissionVisualTone.waiting => AppColors.warningContainer,
  AdmissionVisualTone.success => AppColors.successContainer,
};

String admissionFailureText(AppLocalizations l, Object? failure) {
  if (failure is! SubmissionFailure) return l.admissionNetwork;
  return switch (failure.status) {
    400 => l.admissionBadFields,
    404 => l.admissionMissing,
    409 => l.admissionConflict,
    429 => [
      l.admissionRate,
      if (failure.retryAfter != null)
        Duration(seconds: failure.retryAfter!).toString().split('.').first,
    ].join(' '),
    503 => l.admissionUnavailable,
    _ => l.admissionNetwork,
  };
}

/// Readable server state of one submitted application.
class ApplicationStatusScreen extends ConsumerStatefulWidget {
  const ApplicationStatusScreen({required this.number, super.key});
  final String number;

  @override
  ConsumerState<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState
    extends ConsumerState<ApplicationStatusScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _busy = false;
  Object? _failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  ServerApplication? _entry(AdmissionsDraft? draft) {
    if (draft == null) return null;
    for (final entry in draft.history) {
      if (entry.number == widget.number) return entry;
    }
    return null;
  }

  Future<void> _reload() async {
    if (_busy) return;
    _busy = true;
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      await ref.read(admissionsDraftProvider.notifier).refresh(widget.number);
    } catch (error) {
      if (mounted) setState(() => _failure = error);
    } finally {
      _busy = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showLogin(String login) {
    final l = context.l10n;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.profileUsername),
        content: SelectableText(
          login,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l.admissionDraftClose),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: login));
            },
            icon: const Icon(Icons.copy_outlined),
            label: Text(l.admissionCopyLogin),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final draft = ref.watch(admissionsDraftProvider).asData?.value;
    final entry = _entry(draft);
    final canRestart =
        !_loading &&
        _failure == null &&
        entry?.status == 'rejected' &&
        draft != null &&
        draft.pending == null &&
        draft.history.isNotEmpty &&
        draft.history.first.number == entry!.number;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l.admissionApplicationsHistory),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: _GlassIconButton(
                tooltip: l.retry,
                icon: Icons.refresh_rounded,
                onPressed: _loading ? null : _reload,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading)
            const LinearProgressIndicator(
              color: AppColors.primary,
              minHeight: 2,
              backgroundColor: AppColors.primaryContainer,
            ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                FloatingGlassDock.clearance(context),
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (entry == null)
                          _Notice(
                            icon: Icons.assignment_outlined,
                            text: _failure == null
                                ? l.admissionDraftLoadError
                                : admissionFailureText(l, _failure),
                            action: l.retry,
                            onAction: _reload,
                          )
                        else ...[
                          if (_failure != null)
                            _Notice(
                              icon: Icons.error_outline_rounded,
                              text: admissionFailureText(l, _failure),
                              action: l.retry,
                              onAction: _reload,
                            ),
                          _StatusCard(entry: entry),
                          if (!_loading &&
                              _failure == null &&
                              entry.canActivate &&
                              !entry.isActivated)
                            _ActionTile(
                              icon: Icons.lock_open_outlined,
                              title: lifecycleText(
                                context,
                                'Активируйте аккаунт',
                                'Аккаунтты белсендіріңіз',
                                'Activate your account',
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ActivationScreen(
                                    number: entry.number,
                                    token: entry.applicationToken,
                                  ),
                                ),
                              ),
                            ),
                          if (entry.isActivated)
                            _ActionTile(
                              icon: Icons.visibility_outlined,
                              title: l.admissionShowLogin,
                              onTap: () => _showLogin(entry.activatedLogin!),
                            ),
                          if (canRestart)
                            _ActionTile(
                              icon: Icons.edit_outlined,
                              title: l.admissionRestart,
                              onTap: () => Navigator.pop(context, 'edit'),
                            ),
                          _ActionTile(
                            icon: Icons.support_agent_outlined,
                            title: l.contactsTitle,
                            onTap: () => Navigator.pop(context, 'contacts'),
                          ),
                          const Divider(height: 24, thickness: 1),
                          _DetailsList(
                            program: entry.program,
                            card: entry.card,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.entry});
  final ServerApplication entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final message = switch (entry.status) {
      'accepted' || 'awaiting_contact' => l.admissionAwaitFeedback,
      'rejected' => l.admissionRejectedBody,
      _ => null,
    };
    final updated = entry.updatedAt;
    final showUpdated =
        updated != null &&
        updated.toUtc().difference(entry.submittedAt.toUtc()).inSeconds.abs() >
            1;
    final accent = admissionStatusAccent(admissionVisualTone(entry.status));
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: admissionStatusContainer(
                        admissionVisualTone(entry.status),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      admissionStatusIcon(entry.status),
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      admissionStatusLabel(l, entry.status),
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '№ ${entry.number}',
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _MetaLine(
                  label: l.applicationCreatedAt,
                  value: _dateTime(context, entry.submittedAt),
                ),
                if (showUpdated) ...[
                  const SizedBox(height: 4),
                  _MetaLine(
                    label: l.admissionUpdated,
                    value: _dateTime(context, updated),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsList extends StatelessWidget {
  const _DetailsList({required this.program, required this.card});
  final String program;
  final ApplicantPersonalCard card;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String text(PersonalCardField field) => card.value(field);
    String date(PersonalCardField field) =>
        localizedDate(context, text(field)) ?? text(field);
    final gender = switch (text(PersonalCardField.gender)) {
      'male' => l.admissionDraftMale,
      'female' => l.admissionDraftFemale,
      final value => value,
    };
    final language = switch (text(PersonalCardField.studyLanguage)) {
      'kk' => l.admissionDraftKazakh,
      'ru' => l.admissionDraftRussian,
      'en' => l.admissionDraftEnglish,
      final value => value,
    };
    final sections =
        <_FoldData>[
              _FoldData(l.applicationProgram, Icons.school_outlined, [
                _Fact('', program),
              ]),
              _FoldData(l.admissionDraftPersonalStep, Icons.badge_outlined, [
                _Fact(
                  personalCardFieldLabel(l, PersonalCardField.lastName),
                  text(PersonalCardField.lastName),
                ),
                _Fact(
                  personalCardFieldLabel(l, PersonalCardField.firstName),
                  text(PersonalCardField.firstName),
                ),
                _Fact(
                  personalCardFieldLabel(l, PersonalCardField.middleName),
                  card.noMiddleName
                      ? l.admissionDraftNoMiddleName
                      : text(PersonalCardField.middleName),
                ),
                _Fact(l.admissionDraftGender, gender),
                _Fact(
                  l.admissionDraftBirthDate,
                  date(PersonalCardField.birthDate),
                ),
                _Fact(
                  l.admissionDraftNationality,
                  text(PersonalCardField.nationality),
                ),
                _Fact(
                  l.admissionDraftCitizenship,
                  text(PersonalCardField.citizenship),
                ),
              ]),
              _FoldData(
                l.admissionDraftIdentityStep,
                Icons.contact_page_outlined,
                [
                  _Fact(
                    l.admissionDraftIdentityNumber,
                    text(PersonalCardField.identityNumber),
                  ),
                  _Fact(
                    l.admissionDraftIdentityIssuer,
                    text(PersonalCardField.identityIssuer),
                  ),
                  _Fact(
                    l.admissionDraftIdentityDate,
                    date(PersonalCardField.identityIssuedOn),
                  ),
                  _Fact(l.admissionDraftIin, text(PersonalCardField.iin)),
                ],
              ),
              _FoldData(
                l.admissionDraftEducationStep,
                Icons.menu_book_outlined,
                [
                  _Fact(
                    l.admissionDraftInstitution,
                    text(PersonalCardField.institution),
                  ),
                  _Fact(
                    l.admissionDraftGraduationYear,
                    text(PersonalCardField.graduationYear),
                  ),
                  _Fact(l.admissionDraftStudyLanguage, language),
                  _Fact(
                    l.admissionDraftAddress,
                    text(PersonalCardField.registeredAddress),
                  ),
                  _Fact(l.admissionDraftPhones, text(PersonalCardField.phones)),
                ],
              ),
              _FoldData(l.admissionDraftParentsStep, Icons.people_outline, [
                ..._parent(l, father: true),
                ..._parent(l, father: false),
              ]),
              _FoldData(l.admissionDraftSocialStep, Icons.groups_outlined, [
                _Fact(
                  '',
                  card.socialStatuses
                      .map((status) => personalCardSocialLabel(l, status))
                      .join('\n'),
                ),
              ]),
            ]
            .where(
              (section) =>
                  section.rows.any((row) => row.value.trim().isNotEmpty),
            )
            .toList();
    return Column(
      children: [for (final section in sections) _Fold(data: section)],
    );
  }

  List<_Fact> _parent(AppLocalizations l, {required bool father}) {
    final unknown = father ? card.fatherUnknown : card.motherUnknown;
    final title = father ? l.admissionDraftFather : l.admissionDraftMother;
    if (unknown) return [_Fact(title, l.admissionDraftParentUnknown)];
    final name = father
        ? PersonalCardField.fatherName
        : PersonalCardField.motherName;
    final work = father
        ? PersonalCardField.fatherWork
        : PersonalCardField.motherWork;
    final address = father
        ? PersonalCardField.fatherAddress
        : PersonalCardField.motherAddress;
    return [
      _Fact(title, card.value(name)),
      _Fact(personalCardFieldLabel(l, work), card.value(work)),
      _Fact(personalCardFieldLabel(l, address), card.value(address)),
    ];
  }
}

class _FoldData {
  const _FoldData(this.title, this.icon, this.rows);
  final String title;
  final IconData icon;
  final List<_Fact> rows;
}

class _Fold extends StatefulWidget {
  const _Fold({required this.data});
  final _FoldData data;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final row in widget.data.rows)
        if (row.value.trim().isNotEmpty) row,
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: StudentGlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _IslandHeader(
              icon: widget.data.icon,
              title: widget.data.title,
              expanded: _open,
              onTap: () => setState(() => _open = !_open),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _open
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * .5,
                        ),
                        child: SingleChildScrollView(
                          primary: false,
                          physics: const ClampingScrollPhysics(),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var i = 0; i < rows.length; i++) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.divider,
                                    ),
                                  _FactRow(
                                    label: rows[i].label,
                                    value: rows[i].value,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: StudentGlassCard(
      child: _IslandHeader(
        icon: icon,
        title: title,
        navigate: true,
        onTap: onTap,
      ),
    ),
  );
}

class _IslandHeader extends StatelessWidget {
  const _IslandHeader({
    required this.icon,
    required this.title,
    required this.onTap,
    this.expanded = false,
    this.navigate = false,
  });
  final IconData icon;
  final String title;
  final bool expanded;
  final bool navigate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 12, expanded && !navigate ? 6 : 14),
      child: Row(
        children: [
          _MiniBadge(icon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.left,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: navigate ? AppColors.primary : AppColors.text,
              ),
            ),
          ),
          Icon(
            navigate
                ? Icons.chevron_right
                : expanded
                ? Icons.expand_less
                : Icons.expand_more,
            color: AppColors.primary,
            size: 22,
          ),
        ],
      ),
    ),
  );
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: 18, color: AppColors.primary),
  );
}

class _Fact {
  const _Fact(this.label, this.value);
  final String label;
  final String value;
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.trim().isNotEmpty) ...[
            Text(
              label,
              textAlign: TextAlign.left,
              style: const TextStyle(
                fontSize: 12,
                height: 1.3,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            value,
            textAlign: TextAlign.left,
            style: const TextStyle(
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: StudentGlassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MiniBadge(icon),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onAction,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(action),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label  ',
          style: const TextStyle(
            fontSize: 13,
            height: 1.3,
            color: AppColors.textSecondary,
          ),
        ),
        TextSpan(
          text: value,
          style: const TextStyle(
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      ],
    ),
  );
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.glassSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.glassBorder),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Tooltip(
          message: tooltip,
          child: Icon(
            icon,
            color: onPressed == null
                ? AppColors.textDisabled
                : AppColors.primary,
            size: 20,
          ),
        ),
      ),
    ),
  );
}

String _dateTime(BuildContext context, DateTime value) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .add_Hm()
        .format(value.toLocal());
