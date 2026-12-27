import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_handler.dart';
import '../../../../core/network/session_coordinator.dart';
import '../../../../core/providers/api_providers.dart';
import '../domain/exam_session.dart';

enum ExamTab { upcoming, past, cancelled }

Future<List<ExamSession>> loadExamPages(
  ApiHandler handler,
  ExamTab tab,
  bool Function() active,
) async {
  final exams = <ExamSession>[];
  for (var page = 1; ; page++) {
    if (!active()) throw StateError('Expired schedule');
    final response = await handler.request<Map<String, dynamic>>(
      '/api/timetable/exams/my',
      method: 'GET',
      queryParameters: {'tab': tab.name, 'page': page, 'pageSize': 100},
      options: protectedSessionOptions,
    );
    if (!active()) throw StateError('Expired schedule');
    final body = response.data!;
    if (body['success'] == false) {
      throw const FormatException('Exam request failed');
    }
    final data = body['data'] as Map<String, dynamic>;
    final items = data['items'] as List;
    exams.addAll(items.cast<Map<String, dynamic>>().map(ExamSession.fromJson));
    if (exams.length >= (data['total'] as int)) return exams;
    if (items.isEmpty) throw const FormatException('Incomplete exam page');
  }
}

final examTabProvider = FutureProvider.autoDispose
    .family<List<ExamSession>, ExamTab>((ref, tab) {
      final coordinator = ref.watch(sessionCoordinatorProvider);
      final generation = coordinator.generation;
      final changes = coordinator.generations.listen(
        (_) => ref.invalidateSelf(asReload: true),
      );
      ref.onDispose(changes.cancel);
      return loadExamPages(
        ref.watch(apiHandlerProvider),
        tab,
        () => ref.mounted && coordinator.isCurrent(generation),
      );
    }, retry: (_, _) => null);

typedef ExamSnapshot = ({List<ExamSession> rows, bool error, bool loading});

final examsProvider = Provider.autoDispose<ExamSnapshot>((ref) {
  final tabs = [
    for (final tab in ExamTab.values) ref.watch(examTabProvider(tab)),
  ];
  final unique = {
    for (final result in tabs)
      if (!result.isReloading && !result.hasError)
        for (final exam in result.value ?? const <ExamSession>[])
          exam.idEnc: exam,
  };
  return (
    rows: unique.values.toList(),
    error: tabs.any((t) => t.hasError),
    loading: tabs.any((t) => t.isLoading),
  );
});
