import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_handler.dart';
import '../../../../core/providers/api_providers.dart';
import '../../schedule/application/schedule_references_controller.dart';
import 'syllabus_details_screen.dart';

class SyllabusScreen extends ConsumerStatefulWidget {
  const SyllabusScreen({super.key});

  @override
  ConsumerState<SyllabusScreen> createState() => _SyllabusScreenState();
}

class _SyllabusScreenState extends ConsumerState<SyllabusScreen> {
  late Future<List<Map<String, dynamic>>> _syllabi;

  @override
  void initState() {
    super.initState();
    _syllabi = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await ref.read(apiHandlerProvider).request<Map<String, dynamic>>(
      '/api/syllabus/all',
      method: 'GET',
    );
    final body = response.data;
    final data = body?['data'];
    final items = data is Map ? data['items'] : null;
    if (items is! List) {
      throw const FormatException('Некорректный ответ списка силлабусов');
    }
    return items.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    final references = ref.watch(scheduleReferencesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F2ED),
      appBar: AppBar(
        title: const Text('УМКД'),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _syllabi,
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
                    const Icon(Icons.menu_book_outlined, size: 48, color: AppColors.primary),
                    const SizedBox(height: 12),
                    const Text('Не удалось загрузить силлабусы'),
                    TextButton(
                      onPressed: () => setState(() => _syllabi = _load()),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) return const Center(child: Text('Силлабусы не найдены'));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final subjectId = item['subjectID_Enc']?.toString() ?? '';
              final subject = references.value?.subjects[subjectId] ?? 'Дисциплина';
              final authors = item['authors'];
              final author = authors is List && authors.isNotEmpty && authors.first is Map
                  ? (authors.first as Map)['fullName']?.toString() ?? ''
                  : '';
              final semester = item['lineSemester']?.toString() ?? '—';
              final credits = item['credits']?.toString() ?? '—';
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () {
                    final syllabusId = item['syllabusID_Enc']?.toString() ?? '';
                    if (syllabusId.isEmpty) return;
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => SyllabusDetailsScreen(syllabusId: syllabusId, subject: subject),
                    ));
                  },
                  child: Container(
                    height: 146,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .62),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white.withValues(alpha: .8)),
                      boxShadow: const [
                        BoxShadow(color: Color(0x10000000), blurRadius: 18, offset: Offset(0, 6)),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 42,
                          child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: .11),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.menu_book_outlined, color: AppColors.primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                subject,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: Color(0x99111111)),
                          ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('Семестр $semester · $credits кредитов', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                        if (author.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(author, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0x9E111111))),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
