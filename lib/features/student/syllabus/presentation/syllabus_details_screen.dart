import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_handler.dart';
import '../../../../core/providers/api_providers.dart';
import 'syllabus_material_screen.dart';

class SyllabusDetailsScreen extends ConsumerStatefulWidget {
  const SyllabusDetailsScreen({
    required this.syllabusId,
    required this.subject,
    super.key,
  });

  final String syllabusId;
  final String subject;

  @override
  ConsumerState<SyllabusDetailsScreen> createState() => _SyllabusDetailsScreenState();
}

class _SyllabusDetailsScreenState extends ConsumerState<SyllabusDetailsScreen> {
  late Future<Map<String, dynamic>> _syllabus;

  @override
  void initState() {
    super.initState();
    _syllabus = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final response = await ref.read(apiHandlerProvider).request<Map<String, dynamic>>(
      '/api/syllabus/getSyllabus?syllabusId=${Uri.encodeQueryComponent(widget.syllabusId)}',
      method: 'GET',
    );
    final body = response.data;
    final data = body?['data'];
    if (body?['success'] != true || data is! Map) {
      throw FormatException(body?['message']?.toString() ?? 'Не удалось загрузить силлабус');
    }
    return Map<String, dynamic>.from(data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F2ED),
      appBar: AppBar(
        title: Text(widget.subject, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: const Color(0xFFF4F2ED),
        surfaceTintColor: Colors.transparent,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _syllabus,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.menu_book_outlined, size: 44, color: AppColors.primary),
                    const SizedBox(height: 12),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center),
                    TextButton(
                      onPressed: () => setState(() => _syllabus = _load()),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          final syllabus = snapshot.data!;
          final topics = _maps(syllabus['topics'])
            ..sort((a, b) => _integer(a['displayOrder']).compareTo(_integer(b['displayOrder'])));
          final activityNames = <int, String>{
            0: 'Лекции',
            1: 'Практические занятия',
            2: 'Лабораторные занятия',
            3: 'Самостоятельная работа (СРО)',
            4: 'Работа с преподавателем (СРОП)',
          };
          final groupedTopics = <int, List<Map<String, dynamic>>>{};
          for (final topic in topics) {
            groupedTopics.putIfAbsent(_integer(topic['activityType']), () => []).add(topic);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              _DocumentHeader(subject: widget.subject, syllabus: syllabus),
              _SectionCard(
                number: 1,
                title: 'Общие сведения',
                icon: Icons.info_outline_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FactGrid(items: [
                      ('Кредиты', _value(syllabus['credits'])),
                      ('Язык обучения', _language(syllabus['languageTrack'])),
                      ('Формат обучения', _delivery(syllabus['deliveryFormat'])),
                      ('Статус', _status(syllabus['status'])),
                      ('Версия', _value(syllabus['version'])),
                    ]),
                    _TextFieldBlock(title: 'Цель и задачи дисциплины', text: syllabus['courseAim']),
                    _TextFieldBlock(title: 'Описание дисциплины', text: syllabus['description']),
                    _FactGrid(items: [
                      ('Пререквизиты', _value(syllabus['prerequisites'])),
                      ('Постреквизиты', _value(syllabus['postRequisites'])),
                    ]),
                  ],
                ),
              ),
              _SectionCard(
                number: 2,
                title: 'Выписка из учебного плана',
                icon: Icons.view_list_outlined,
                child: _maps(syllabus['planEntries']).isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: _maps(syllabus['planEntries']).asMap().entries.map((entry) {
                          final row = entry.value;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .58),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withValues(alpha: .85)),
                            ),
                            child: ExpansionTile(
                              initiallyExpanded: false,
                              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                              leading: const Icon(Icons.calendar_month_outlined, size: 18, color: AppColors.primary),
                              title: Text(
                                '${_value(row['courseYear'])} курс · ${_value(row['semester'])} семестр',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                'Форма контроля: ${_first(row['controlFormName'], row['controlForm'])}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              children: [
                                _FactGrid(items: [
                                  ('Лекции', '${_value(row['lectureHours'])} ч.'),
                                  ('Практика', '${_value(row['practiceHours'])} ч.'),
                                  ('Лабораторные', '${_value(row['labHours'])} ч.'),
                                  ('СРОП', '${_value(row['sropHours'])} ч.'),
                                  ('СРО', '${_value(row['sroHours'])} ч.'),
                                  ('Всего часов', '${_value(row['maxHours'])}'),
                                  ('Кредиты', '${_value(row['credits'])}'),
                                ]),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              _SectionCard(
                number: 3,
                title: 'Преподаватели',
                icon: Icons.people_outline_rounded,
                child: _maps(syllabus['instructors']).isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: _maps(syllabus['instructors']).map((person) => _SubCard(
                          title: _first(person['fullName'], 'Преподаватель'),
                          subtitle: _integer(person['role']) == 0 ? 'Автор силлабуса' : 'Преподаватель',
                          icon: Icons.person_outline_rounded,
                        )).toList(),
                      ),
              ),
              _SectionCard(
                number: 4,
                title: 'Результаты обучения',
                icon: Icons.flag_outlined,
                child: _maps(syllabus['outcomes']).isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: _maps(syllabus['outcomes']).map((outcome) => _SubCard(
                          title: _first(outcome['outcomeCode'], 'Результат обучения'),
                          subtitle: _value(outcome['description']),
                          icon: Icons.check_circle_outline_rounded,
                        )).toList(),
                      ),
              ),
              _SectionCard(
                number: 5,
                title: 'Оценивание',
                icon: Icons.assessment_outlined,
                child: _maps(syllabus['assessments']).isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: _maps(syllabus['assessments']).map((assessment) {
                          final weight = _number(assessment['weight']);
                          return _SubCard(
                            title: '${_first(assessment['assessmentTypeName'], assessment['assessmentType'])} · ${weight.toStringAsFixed(weight.truncateToDouble() == weight ? 0 : 1)}%',
                            subtitle: _value(assessment['description']),
                            icon: Icons.pie_chart_outline_rounded,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (weight / 100).clamp(0, 1),
                                minHeight: 6,
                                backgroundColor: const Color(0x151F6E77),
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
              _SectionCard(
                number: 6,
                title: 'Литература',
                icon: Icons.local_library_outlined,
                child: _maps(syllabus['literature']).isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: _maps(syllabus['literature']).map((book) {
                          final type = _integer(book['literatureType']);
                          return _SubCard(
                            title: _literatureType(type),
                            subtitle: _first(book['citation'], book['title']),
                            icon: Icons.menu_book_outlined,
                          );
                        }).toList(),
                      ),
              ),
              _SectionCard(
                number: 7,
                title: 'Дополнительные сведения',
                icon: Icons.notes_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TextFieldBlock(title: 'Компетенции', text: syllabus['competencies']),
                    _TextFieldBlock(title: 'Методы оценивания', text: syllabus['assessmentMethods']),
                    _TextFieldBlock(title: 'Задания по исследовательским навыкам', text: syllabus['researchSkillsTasks']),
                    _TextFieldBlock(title: 'Методы и подходы к обучению', text: syllabus['teachingApproaches']),
                    _TextFieldBlock(title: 'Поддержка обучающихся с особыми потребностями', text: syllabus['specialNeedsSupport']),
                    _TextFieldBlock(title: 'Политика курса', text: syllabus['coursePolicy']),
                  ],
                ),
              ),
              _SectionCard(
                number: 8,
                title: 'Тематический план',
                icon: Icons.topic_outlined,
                child: groupedTopics.isEmpty
                    ? const _EmptyText()
                    : Column(
                        children: groupedTopics.entries.map((entry) => _TopicGroup(
                          title: activityNames[entry.key] ?? 'Другие занятия',
                          topics: entry.value,
                        )).toList(),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({required this.subject, required this.syllabus});

  final String subject;
  final Map<String, dynamic> syllabus;

  @override
  Widget build(BuildContext context) {
    final authors = _maps(syllabus['instructors']).map((p) => p['fullName']).where((n) => n != null).join(', ');
    final semesters = _maps(syllabus['planEntries'])
        .map((row) => row['semester'])
        .where((value) => value != null)
        .map((value) => value.toString())
        .toSet()
        .toList()
      ..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    final semesterLabel = semesters.isEmpty ? _value(syllabus['lineSemester']) : semesters.join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x241F6E77), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('СИЛЛАБУС', style: TextStyle(color: Color(0xCFF7FBFC), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          Text(subject, style: const TextStyle(color: Color(0xFFF7FBFC), fontSize: 20, height: 1.2, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeaderPill('${_value(syllabus['credits'])} кредитов'),
              _HeaderPill('Семестр $semesterLabel'),
              _HeaderPill('Версия ${_value(syllabus['version'])}'),
            ],
          ),
          if (authors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(authors, style: const TextStyle(color: Color(0xE6F7FBFC), fontSize: 13, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
    child: Text(text, style: const TextStyle(color: Color(0xFFF7FBFC), fontSize: 11, fontWeight: FontWeight.w700)),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.number, required this.title, required this.icon, required this.child});
  final int number;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 18, offset: Offset(0, 5))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .58),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: .85)),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .10), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            title: Text('$number. $title', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF111111))),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .55),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _FactGrid extends StatelessWidget {
  const _FactGrid({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 420 ? 3 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) => SizedBox(
            width: width,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF6F6F4), borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.$1, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0x99111111))),
                  const SizedBox(height: 4),
                  Text(item.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.3, color: Color(0xFF111111))),
                ],
              ),
            ),
          )).toList(),
        );
      }),
    );
  }
}

class _TextFieldBlock extends StatelessWidget {
  const _TextFieldBlock({required this.title, required this.text});
  final String title;
  final dynamic text;

  @override
  Widget build(BuildContext context) {
    final value = text?.toString().trim() ?? '';
    if (value.isEmpty) return const SizedBox.shrink();
    final preview = value.replaceAll(RegExp(r'\s+'), ' ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .50),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x14111111)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
        subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0x99111111))),
        children: [SelectableText(value, style: const TextStyle(fontSize: 13, height: 1.52, color: Color(0xE6111111)))],
      ),
    );
  }
}

class _SubCard extends StatelessWidget {
  const _SubCard({required this.title, required this.subtitle, required this.icon, this.child});
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .58), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: .85))),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w700)),
              if (subtitle.trim().isNotEmpty && subtitle != '—') ...[
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, height: 1.45, color: Color(0xA6111111))),
              ],
              if (child != null) ...[const SizedBox(height: 8), child!],
            ],
          ),
        ),
      ],
    ),
  );
}

class _TopicGroup extends StatelessWidget {
  const _TopicGroup({required this.title, required this.topics});
  final String title;
  final List<Map<String, dynamic>> topics;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: const Color(0xFFF7F7F5), borderRadius: BorderRadius.circular(18)),
    child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      iconColor: AppColors.primary,
      collapsedIconColor: const Color(0x99111111),
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      subtitle: Text('${topics.length} разделов', style: const TextStyle(fontSize: 11)),
      children: topics.map((topic) {
        final allocations = _maps(topic['allocations']);
        final allocationText = allocations.map((a) => '${_value(a['hours'])} ч. · ${_value(a['maxPoints'])} баллов').join('   ');
        final weekFrom = topic['weekFrom'];
        final weekTo = topic['weekTo'];
        final week = weekFrom == null ? '' : weekTo != null && weekTo != weekFrom ? '$weekFrom–$weekTo неделя' : '$weekFrom неделя';
        final description = _value(topic['description']);
        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .64), borderRadius: BorderRadius.circular(14)),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 10),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            title: Text(_first(topic['title'], 'Тема без названия'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            subtitle: week.isEmpty ? null : Text(week, style: const TextStyle(fontSize: 11, color: AppColors.primary)),
            children: [
              if (description != '—') Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
              if (allocationText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(allocationText, style: const TextStyle(fontSize: 11, color: Color(0x99111111))),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SyllabusMaterialScreen(
                        topic: topic,
                        activityName: title,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('Открыть материал'),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    ),
  );
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Text('В этом разделе пока нет данных', style: TextStyle(fontSize: 13, color: Color(0x99111111))),
  );
}

List<Map<String, dynamic>> _maps(dynamic value) => value is List
    ? value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
    : <Map<String, dynamic>>[];

String _value(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return '—';
  return value.toString();
}

String _first(dynamic first, dynamic second) {
  final a = first?.toString().trim() ?? '';
  if (a.isNotEmpty && a != 'null') return a;
  return _value(second);
}

int _integer(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
double _number(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

String _language(dynamic value) => switch (_integer(value)) {
  0 => 'Қазақша',
  1 => 'Русский',
  2 => 'English',
  _ => _value(value),
};

String _delivery(dynamic value) => switch (_integer(value)) {
  0 => 'Очно',
  1 => 'Дистанционно',
  2 => 'Смешанный',
  _ => _value(value),
};

String _status(dynamic value) => switch (_integer(value)) {
  0 => 'Черновик',
  1 => 'На проверке',
  2 => 'Утверждён',
  3 => 'Возвращён',
  4 => 'В архиве',
  _ => _value(value),
};

String _literatureType(int type) => switch (type) {
  0 => 'Основная литература',
  1 => 'Дополнительная литература',
  2 => 'Электронный ресурс',
  _ => 'Литература',
};
