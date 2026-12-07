import 'dart:async';

import '../data/api_faq_repository.dart';

import 'package:flutter/material.dart';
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

  String label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk,
        'en' => en,
        _ => ru,
      };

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
      'not_for_app' => label(
        'Раздел пока недоступен',
        'Бөлім әзірге қолжетімсіз',
        'This section is unavailable',
      ),
      'rate_limited' => label(
        'Слишком много запросов. Повторите позже.',
        'Сұраулар тым көп. Кейінірек қайталаңыз.',
        'Too many requests. Try again later.',
      ),
      _ => label(
        'Не удалось загрузить вопросы',
        'Сұрақтар жүктелмеді',
        'Could not load questions',
      ),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.primary, size: 36),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            TextButton(
              onPressed: _waiting ? null : refresh,
              child: Text(label('Повторить', 'Қайталау', 'Retry')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: UniversalAppBar(
      title: Text(
        label(
          'Частые вопросы',
          'Жиі қойылатын сұрақтар',
          'Frequently asked questions',
        ),
      ),
    ),
    body: ref
        .watch(faqProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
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
                                              label(
                                                'О поступлении — понятно',
                                                'Оқуға түсу туралы',
                                                'Admission, explained',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              label(
                                                'Документы, экзамены и обучение',
                                                'Құжаттар, емтихандар және оқу',
                                                'Documents, exams and study',
                                              ),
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
                                      hintText: label(
                                        'Найти ответ',
                                        'Жауап іздеу',
                                        'Find an answer',
                                      ),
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
                                              tooltip: label(
                                                'Очистить',
                                                'Тазалау',
                                                'Clear',
                                              ),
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
                            label(
                              'Вопросов: ${filtered.length}',
                              'Сұрақтар: ${filtered.length}',
                              'Questions: ${filtered.length}',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (filtered.isEmpty)
                            StudentGlassCard(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.search_off_rounded,
                                      size: 32,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      questions.isEmpty
                                          ? label(
                                              'Вопросов пока нет',
                                              'Әзірге сұрақтар жоқ',
                                              'No questions yet',
                                            )
                                          : label(
                                              'По вашему запросу ничего не найдено',
                                              'Сұрауыңыз бойынша ештеңе табылмады',
                                              'No matching questions',
                                            ),
                                      textAlign: TextAlign.center,
                                    ),
                                    if (questions.isNotEmpty)
                                      TextButton(
                                        onPressed: () =>
                                            setState(_search.clear),
                                        child: Text(
                                          label(
                                            'Сбросить поиск',
                                            'Іздеуді қалпына келтіру',
                                            'Reset search',
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          for (final item in filtered)
                            StudentGlassCard(
                              key: ValueKey(item.id),
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ExpansionTile(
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
                                    color: Color(0xFF111111),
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
                                label(
                                  'Остались вопросы?',
                                  'Сұрақтарыңыз қалды ма?',
                                  'Still have questions?',
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                label(
                                  'Связаться с приёмной комиссией',
                                  'Қабылдау комиссиясына хабарласу',
                                  'Contact admissions',
                                ),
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
                            label(
                              'Ответы носят справочный характер. Актуальные требования уточняйте в приёмной комиссии.',
                              'Жауаптар анықтамалық сипатта берілген. Өзекті талаптарды қабылдау комиссиясынан нақтылаңыз.',
                              'Answers are for reference. Confirm current requirements with admissions.',
                            ),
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
