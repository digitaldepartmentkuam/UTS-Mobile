/// Разделы уведомлений. Числа совпадают с `NotificationCategory` сервера
/// (UTS-MS, UTS.MS-Notifications) и с порядком на сайте.
enum NotificationCategory {
  announcements(0),
  events(1),
  clubs(2),
  testing(3),
  tasks(4),
  vlectures(5),
  syllabus(6),
  timetable(7),
  kpi(8),
  account(9),
  banners(10),
  students(11),
  activity(12),
  support(13),
  documents(14),
  dormitories(16);

  const NotificationCategory(this.id);
  final int id;

  /// Неизвестный раздел (сервер мог добавить новый) возвращает `null`.
  static NotificationCategory? fromId(int? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

/// Как приходят push: сразу, вечерней сводкой или никак. Совпадает с `PushMode` сервера.
enum PushMode {
  instant(0),
  digest(1),
  off(2);

  const PushMode(this.id);
  final int id;

  static PushMode fromId(int? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return PushMode.instant;
  }
}

/// Фильтр списка входящих (`scope` сервера).
enum NotificationScope {
  all('all'),
  unread('unread'),
  confirm('confirm');

  const NotificationScope(this.wire);
  final String wire;
}

/// Одно уведомление. Объединённые похожие (`count` > 1) приходят одной строкой.
class AppNotification {
  const AppNotification({
    required this.idEnc,
    required this.categoryId,
    required this.type,
    required this.title,
    required this.text,
    required this.at,
    this.link,
    this.isHigh = false,
    this.isEmergency = false,
    this.needsConfirmation = false,
    this.confirmedAt,
    this.readAt,
    this.count = 1,
    this.announcementIdEnc,
    this.from,
  });

  final String idEnc;
  final int categoryId;
  final String type;
  final String title;
  final String text;
  final String? link;
  final bool isHigh;
  final bool isEmergency;
  final bool needsConfirmation;
  final DateTime? confirmedAt;
  final DateTime? readAt;
  final DateTime at;
  final int count;
  final String? announcementIdEnc;
  final String? from;

  NotificationCategory? get category => NotificationCategory.fromId(categoryId);
  bool get isRead => readAt != null;
  bool get awaitsConfirmation => needsConfirmation && confirmedAt == null;

  AppNotification copyWith({DateTime? readAt, DateTime? confirmedAt}) =>
      AppNotification(
        idEnc: idEnc,
        categoryId: categoryId,
        type: type,
        title: title,
        text: text,
        at: at,
        link: link,
        isHigh: isHigh,
        isEmergency: isEmergency,
        needsConfirmation: needsConfirmation,
        confirmedAt: confirmedAt ?? this.confirmedAt,
        readAt: readAt ?? this.readAt,
        count: count,
        announcementIdEnc: announcementIdEnc,
        from: from,
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final id = json['notificationID_Enc'];
    final title = json['title'];
    final text = json['text'];
    final at = json['at'];
    if (id is! String || id.isEmpty || title is! String || text is! String) {
      throw const FormatException('Invalid notification');
    }
    if (at is! String) throw const FormatException('Invalid notification time');
    return AppNotification(
      idEnc: id,
      categoryId: _int(json['category']) ?? -1,
      type: json['type'] as String? ?? '',
      title: title,
      text: text,
      link: _nonEmpty(json['link']),
      isHigh: (_int(json['priority']) ?? 0) >= 1,
      isEmergency: json['isEmergency'] == true,
      needsConfirmation: json['needsConfirmation'] == true,
      confirmedAt: _date(json['confirmedAt']),
      readAt: _date(json['readAt']),
      at: DateTime.parse(at),
      count: (_int(json['count']) ?? 1).clamp(1, 1 << 20),
      announcementIdEnc: _nonEmpty(json['announcementID_Enc']),
      from: _nonEmpty(json['from']),
    );
  }
}

/// Страница входящих.
class InboxPage {
  const InboxPage({
    required this.items,
    required this.total,
    required this.unread,
    required this.needConfirm,
  });

  final List<AppNotification> items;
  final int total;
  final int unread;
  final int needConfirm;

  factory InboxPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) throw const FormatException('Missing items');
    return InboxPage(
      items: [
        for (final item in rawItems)
          if (item is Map<String, dynamic>) AppNotification.fromJson(item),
      ],
      total: _int(json['total']) ?? 0,
      unread: _int(json['unread']) ?? 0,
      needConfirm: _int(json['needConfirm']) ?? 0,
    );
  }
}

/// Число непрочитанных (значок на колокольчике).
class InboxCount {
  const InboxCount({
    required this.unread,
    required this.needConfirm,
    this.pollSeconds = 0,
  });

  final int unread;
  final int needConfirm;
  final int pollSeconds;

  factory InboxCount.fromJson(Map<String, dynamic> json) => InboxCount(
    unread: _int(json['unread']) ?? 0,
    needConfirm: _int(json['needConfirm']) ?? 0,
    pollSeconds: _int(json['pollSeconds']) ?? 0,
  );
}

/// Настройки уведомлений учётной записи — общие с сайтом.
class NotificationPrefs {
  const NotificationPrefs({
    required this.muted,
    required this.categories,
    required this.unmutable,
    required this.pushMode,
    required this.quietEnabled,
    required this.quietFrom,
    required this.quietTo,
    required this.digestHour,
    required this.pushDevices,
  });

  /// Отключённые разделы (id).
  final Set<int> muted;

  /// Все разделы в порядке показа (id).
  final List<int> categories;

  /// Разделы, которые отключить нельзя (например «Учётная запись»).
  final Set<int> unmutable;
  final PushMode pushMode;
  final bool quietEnabled;

  /// Минуты после полуночи по времени кампуса.
  final int quietFrom;
  final int quietTo;
  final int digestHour;

  /// Сколько устройств (браузеров и телефонов) получают push.
  final int pushDevices;

  bool isMuted(int categoryId) => muted.contains(categoryId);
  bool canMute(int categoryId) => !unmutable.contains(categoryId);

  NotificationPrefs copyWith({
    Set<int>? muted,
    PushMode? pushMode,
    bool? quietEnabled,
    int? quietFrom,
    int? quietTo,
    int? pushDevices,
  }) => NotificationPrefs(
    muted: muted ?? this.muted,
    categories: categories,
    unmutable: unmutable,
    pushMode: pushMode ?? this.pushMode,
    quietEnabled: quietEnabled ?? this.quietEnabled,
    quietFrom: quietFrom ?? this.quietFrom,
    quietTo: quietTo ?? this.quietTo,
    digestHour: digestHour,
    pushDevices: pushDevices ?? this.pushDevices,
  );

  factory NotificationPrefs.fromJson(Map<String, dynamic> json) {
    Set<int> ids(Object? value) => value is List
        ? {
            for (final v in value)
              if (v is int) v,
          }
        : <int>{};
    final categories = json['categories'];
    return NotificationPrefs(
      muted: ids(json['muted']),
      categories: categories is List
          ? [
              for (final v in categories)
                if (v is int) v,
            ]
          : [for (final c in NotificationCategory.values) c.id],
      unmutable: ids(json['unmutable']),
      pushMode: PushMode.fromId(_int(json['pushMode'])),
      quietEnabled: json['quietEnabled'] == true,
      quietFrom: _int(json['quietFrom']) ?? 22 * 60,
      quietTo: _int(json['quietTo']) ?? 8 * 60,
      digestHour: _int(json['digestHour']) ?? 19,
      pushDevices: _int(json['pushDevices']) ?? 0,
    );
  }
}

int? _int(Object? value) => value is int ? value : null;

String? _nonEmpty(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

DateTime? _date(Object? value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;
