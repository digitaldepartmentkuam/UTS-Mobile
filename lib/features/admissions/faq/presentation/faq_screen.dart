import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/admissions/faq/application/faq_providers.dart';
import 'package:flutter_application_1/features/admissions/faq/domain/faq_item.dart';
import 'package:flutter_application_1/features/admissions/contacts/presentation/contacts_screen.dart';

class FaqScreen extends ConsumerStatefulWidget {
  const FaqScreen({super.key});

  @override
  ConsumerState<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends ConsumerState<FaqScreen> {
  String _search = '';
  FaqCategory? _category;

  String _categoryName(FaqCategory category) {
    return switch (category) {
      FaqCategory.admission => 'Поступление',
      FaqCategory.documents => 'Документы',
      FaqCategory.testing => 'ЕНТ и экзамены',
      FaqCategory.tuition => 'Стоимость обучения',
    };
  }

  List<FaqItem> _filter(List<FaqItem> questions) {
    final query = _search.trim().toLowerCase();

    return questions.where((item) {
      final matchesCategory = _category == null || item.category == _category;

      final matchesSearch =
          item.question.toLowerCase().contains(query) ||
          item.answer.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final faqAsync = ref.watch(faqProvider);

    return Scaffold(
      appBar: const UniversalAppBar(title: Text('Частые вопросы')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: faqAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Не удалось загрузить вопросы'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        ref.invalidate(faqProvider);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
              data: (questions) {
                final filtered = _filter(questions);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                  children: [
                    Text(
                      'Чем мы можем помочь?',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Ответы на популярные вопросы '
                      'о поступлении в университет.',
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Поиск вопроса',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        setState(() => _search = value);
                      },
                    ),

                    const SizedBox(height: 16),

                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: const Text('Все'),
                              selected: _category == null,
                              onSelected: (_) {
                                setState(() => _category = null);
                              },
                            ),
                          ),
                          for (final category in FaqCategory.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(_categoryName(category)),
                                selected: _category == category,
                                onSelected: (_) {
                                  setState(() => _category = category);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      'Найдено вопросов: ${filtered.length}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),

                    const SizedBox(height: 12),

                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: Text('Вопросы не найдены')),
                      )
                    else
                      for (final item in filtered)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          clipBehavior: Clip.antiAlias,
                          child: ExpansionTile(
                            key: PageStorageKey(item.id),
                            title: Text(
                              item.question,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              16,
                            ),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.answer,
                                style: const TextStyle(height: 1.5),
                              ),
                            ],
                          ),
                        ),

                    const SizedBox(height: 20),

                    Card(
                      color: AppColors.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Не нашли ответ?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text('Обратитесь в приёмную комиссию.'),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const ContactsScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.support_agent_outlined),
                              label: const Text('Контакты'),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Ответы носят справочный характер. '
                      'Актуальные требования уточняйте '
                      'в приёмной комиссии.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
