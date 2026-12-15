import 'syllabus_models.dart';

/// Тип зачисления, найденный в силлабусе (в плане или в нагрузке тем).
class SyllabusEnrollmentType {
  const SyllabusEnrollmentType({required this.idEnc, required this.name});

  final String idEnc;

  /// Имя из ответа, если оно присутствует. Иначе `null`, и UI показывает номер варианта.
  final String? name;
}

/// Данные силлабуса, отфильтрованные по одному `enrollmentTypeID_Enc`.
///
/// Правила:
/// - выписка и тематический план видны только для выбранного типа;
/// - тема с нагрузкой только для других типов не показывается;
/// - тема без нагрузки вообще остается в плане (её нельзя привязать к другому типу);
/// - числа из разных типов никогда не суммируются;
/// - если тип не выбран или недоступен — данных нет, а тип не выбирается автоматически.
class SyllabusEnrollmentView {
  const SyllabusEnrollmentView._({
    required this.types,
    required this.requestedId,
    required this.selectedId,
    required this.planEntries,
    required this.topics,
  });

  factory SyllabusEnrollmentView.forSelection(
    SyllabusDetails details,
    String? requestedId,
  ) {
    final types = _collectTypes(details);
    final requested = requestedId?.trim();
    final id = requested == null || requested.isEmpty ? null : requested;
    final available = id != null && types.any((type) => type.idEnc == id);
    if (id == null || !available) {
      return SyllabusEnrollmentView._(
        types: types,
        requestedId: id,
        selectedId: null,
        planEntries: const [],
        topics: const [],
      );
    }

    final plan = [
      for (final entry in details.planEntries)
        if (entry.enrollmentTypeIdEnc == id) entry,
    ]..sort(_comparePlanEntries);

    final topics =
        [
          for (final topic in details.topics)
            // Тема без нагрузки не привязана к другому типу, поэтому остаётся в плане.
            if (topic.allocations.isEmpty ||
                topic.allocations.any((a) => a.enrollmentTypeIdEnc == id))
              SyllabusTopicPlan(
                topic: topic,
                allocations: [
                  for (final allocation in topic.allocations)
                    if (allocation.enrollmentTypeIdEnc == id) allocation,
                ],
              ),
        ]..sort(
          (a, b) => (a.topic.displayOrder ?? _unordered).compareTo(
            b.topic.displayOrder ?? _unordered,
          ),
        );

    return SyllabusEnrollmentView._(
      types: types,
      requestedId: id,
      selectedId: id,
      planEntries: plan,
      topics: topics,
    );
  }

  /// Представление для экрана деталей без ручного выбора типа зачисления:
  /// - если передан `requestedId` и он есть в силлабусе — фильтрует по нему;
  /// - если в силлабусе ровно один тип — фильтрует по нему;
  /// - иначе показывает строки плана и темы как есть, не суммируя часы разных типов.
  factory SyllabusEnrollmentView.resolved(
    SyllabusDetails details,
    String? requestedId,
  ) {
    final types = _collectTypes(details);
    final requested = requestedId?.trim();
    final id = requested == null || requested.isEmpty ? null : requested;
    if (id != null && types.any((type) => type.idEnc == id)) {
      return SyllabusEnrollmentView.forSelection(details, id);
    }
    if (types.length == 1) {
      return SyllabusEnrollmentView.forSelection(details, types.single.idEnc);
    }

    final plan = [...details.planEntries]..sort(_comparePlanEntries);
    final topics =
        [
          for (final topic in details.topics)
            SyllabusTopicPlan(topic: topic, allocations: topic.allocations),
        ]..sort(
          (a, b) => (a.topic.displayOrder ?? _unordered).compareTo(
            b.topic.displayOrder ?? _unordered,
          ),
        );

    return SyllabusEnrollmentView._(
      types: types,
      requestedId: id,
      selectedId: null,
      planEntries: plan,
      topics: topics,
    );
  }

  /// Все типы зачисления силлабуса в порядке появления.
  final List<SyllabusEnrollmentType> types;

  /// Значение, переданное из навигации или выбранное в UI, как есть.
  final String? requestedId;

  /// Активный тип. `null`, если не выбран или недоступен.
  final String? selectedId;
  final List<SyllabusPlanEntry> planEntries;
  final List<SyllabusTopicPlan> topics;

  bool get hasSelection => selectedId != null;

  static const _unordered = 1 << 30;

  static List<SyllabusEnrollmentType> _collectTypes(SyllabusDetails details) {
    final names = <String, String?>{};
    void add(String? id, String? name) {
      if (id == null) return;
      names.putIfAbsent(id, () => null);
      names[id] ??= name;
    }

    for (final entry in details.planEntries) {
      add(entry.enrollmentTypeIdEnc, entry.enrollmentTypeName);
    }
    for (final topic in details.topics) {
      for (final allocation in topic.allocations) {
        add(allocation.enrollmentTypeIdEnc, allocation.enrollmentTypeName);
      }
    }
    return [
      for (final entry in names.entries)
        SyllabusEnrollmentType(idEnc: entry.key, name: entry.value),
    ];
  }

  static int _comparePlanEntries(SyllabusPlanEntry a, SyllabusPlanEntry b) {
    final year = _sortKey(a.courseYear).compareTo(_sortKey(b.courseYear));
    if (year != 0) return year;
    return _sortKey(a.semester).compareTo(_sortKey(b.semester));
  }

  static int _sortKey(String? value) => int.tryParse(value ?? '') ?? _unordered;
}

/// Тема тематического плана с нагрузкой только выбранного типа зачисления.
class SyllabusTopicPlan {
  const SyllabusTopicPlan({required this.topic, required this.allocations});

  final SyllabusTopic topic;

  /// Только нагрузки выбранного типа. Пусто, если для него нагрузки нет.
  final List<SyllabusAllocation> allocations;
}
