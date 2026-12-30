import 'package:flutter_application_1/l10n/localization_extensions.dart';

import 'dart:async';

import 'package:flutter_application_1/shared/widgets/app_expansion_tile.dart';

import '../data/api_faq_repository.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/faq_providers.dart';
import '../../contacts/presentation/contacts_screen.dart';

class FaqScreen extends ConsumerStatefulWidget {
  const FaqScreen({super.key});
  @override
  ConsumerState<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends ConsumerState<FaqScreen> {
  final _search = TextEditingController();
  Timer? _retryTimer;
  DateTime? _retryAt;
  bool get _waiting => _retryAt?.isAfter(DateTime.now().toUtc()) == true;

  @override
  void dispose() {
    _retryTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (_waiting) return;
    ref.invalidate(faqProvider);
    try {
      await ref.read(faqProvider.future);
    } catch (_) {}
  }

  Widget errorView(Object error) {
    final failure = error is FaqFailure ? error : const FaqFailure('error');
    _retryAt = failure.retryAt;
    if (_waiting && !(_retryTimer?.isActive ?? false)) {
      _retryTimer = Timer(_retryAt!.difference(DateTime.now().toUtc()), () {
        if (mounted) setState(() {});
      });
    }
    final message = switch (failure.code) {
      'not_for_app' => context.l10n.admissionFaqUnavailable,
      'rate_limited' => context.l10n.admissionRate,
      _ => context.l10n.admissionFaqLoadError,
    };
    return Padding(
      padding: EdgeInsets.only(
        bottom: FloatingGlassDock.clearance(context, spacing: 0),
      ),
      child: AppStateView(
        compact: false,
        icon: failure.code == 'not_for_app'
            ? Icons.lock_outline
            : Icons.error_outline,
        tone: AppStateTone.error,
        title: message,
        actionLabel: context.l10n.lockRetry,
        onAction: _waiting ? null : refresh,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: UniversalAppBar(title: Text(context.l10n.supportHubFaqTitle)),
    body: ref
        .watch(faqProvider)
        .when(
          loading: () => const AppStateView.loading(compact: false),
          skipLoadingOnRefresh: false,
          error: (error, _) => errorView(error),
          data: (questions) {
            _retryAt = null;
            final query = _search.text.trim().toLowerCase();
            final filtered = questions
                .where(
                  (item) =>
                      (item.question.toLowerCase().contains(query) ||
                      item.answer.toLowerCase().contains(query)),
                )
                .toList();
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  FloatingGlassDock.clearance(context),
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          StudentGlassCard(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: .08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.question_answer_outlined,
                                          color: AppColors.primary,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              context.l10n.admissionFaqHero,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              context.l10n.admissionFaqTopics,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _search,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      hintText: context.l10n.admissionFaqSearch,
                                      hintStyle: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        color: AppColors.primary,
                                        size: 21,
                                      ),
                                      suffixIcon: _search.text.isEmpty
                                          ? null
                                          : IconButton(
                                              tooltip: context.l10n.commonClear,
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 19,
                                              ),
                                              onPressed: () =>
                                                  setState(_search.clear),
                                            ),
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white.withValues(
                                        alpha: .7,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.l10n.admissionFaqQuestionCount(
                              filtered.length,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (filtered.isEmpty)
                            AppStateView(
                              icon: questions.isEmpty
                                  ? Icons.inbox_outlined
                                  : Icons.search_off,
                              title: questions.isEmpty
                                  ? context.l10n.admissionFaqEmpty
                                  : context.l10n.admissionFaqNoMatches,
                              actionLabel: questions.isEmpty
                                  ? null
                                  : context.l10n.admissionFaqResetSearch,
                              onAction: questions.isEmpty
                                  ? null
                                  : () => setState(_search.clear),
                            ),
                          for (final item in filtered)
                            StudentGlassCard(
                              key: ValueKey(item.id),
                              margin: const EdgeInsets.only(bottom: 10),
                              child: AppExpansionTile(
                                key: PageStorageKey('faq-${item.id}'),
                                shape: const Border(),
                                collapsedShape: const Border(),
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  18,
                                ),
                                iconColor: AppColors.primary,
                                collapsedIconColor: AppColors.primary,
                                leading: const Icon(
                                  Icons.help_outline_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                                title: Text(
                                  item.question,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 14,
                                    height: 1.35,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                expandedCrossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  const Divider(
                                    height: 20,
                                    color: AppColors.divider,
                                  ),
                                  Text(
                                    item.answer,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.6,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          StudentGlassCard(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: const Icon(
                                Icons.support_agent_outlined,
                                color: AppColors.primary,
                              ),
                              title: Text(
                                context.l10n.admissionFaqMoreQuestions,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                context.l10n.admissionFaqContact,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primary,
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ContactsScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.l10n.admissionFaqDisclaimer,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
  );
}
