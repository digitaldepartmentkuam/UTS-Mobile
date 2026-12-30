/// Куда ведёт ссылка уведомления.
///
/// Сервер отдаёт веб-пути (`/home/timetable/my`, `/home/tasks/my`, …): их менять
/// не будут, поэтому приложение само сопоставляет путь с экраном. Это только
/// навигация: содержимое push приложению не доверяется, данные всегда читаются
/// с сервера.
sealed class NotificationTarget {
  const NotificationTarget();
}

/// Открыть входящие (ссылка неизвестна или экрана для неё в приложении ещё нет).
final class InboxTarget extends NotificationTarget {
  const InboxTarget();
}

/// Открыть расписание студента.
final class ScheduleTarget extends NotificationTarget {
  const ScheduleTarget();
}

/// Открыть службу поддержки (ответ колл-центра). Это только переход: переписка
/// читается с сервера, содержимое push ей не доверяется.
final class SupportTarget extends NotificationTarget {
  const SupportTarget();
}

/// Открыть «Общежитие» студента: его место и статус заявки.
final class DormitoryTarget extends NotificationTarget {
  const DormitoryTarget();
}

/// Открыть адрес в браузере. Только адреса университета (`trustedHost`).
final class ExternalTarget extends NotificationTarget {
  const ExternalTarget(this.uri);
  final Uri uri;
}

/// Сопоставляет [link] уведомления с экраном.
///
/// * пустая ссылка и `/home/notifications` → входящие;
/// * `/home/timetable/...` → расписание;
/// * `/home/support` → служба поддержки (рабочее место оператора
///   `/home/support/desk` — страница сайта, приложению не нужна);
/// * `/home/dormitories/my` → «Общежитие» студента (остальные страницы
///   общежития — для коменданта, на сайте);
/// * прочие `/home/...` (задачи, тесты, клубы…): экранов в приложении пока нет,
///   остаёмся во входящих;
/// * абсолютный `https`-адрес открывается в браузере только если хост равен
///   [trustedHost], иначе ссылка игнорируется (защита от фишинга);
/// * любой другой путь вида `/...` — адрес на [trustedHost].
NotificationTarget resolveNotificationLink(
  String? link, {
  required String trustedHost,
}) {
  final raw = link?.trim();
  if (raw == null || raw.isEmpty) return const InboxTarget();

  if (raw.startsWith('/') && !raw.startsWith('//')) {
    final path = Uri.tryParse(raw)?.path ?? raw;
    if (path == '/home/notifications') return const InboxTarget();
    if (path == '/home/timetable' || path.startsWith('/home/timetable/')) {
      return const ScheduleTarget();
    }
    if (path == '/home/support') return const SupportTarget();
    if (path == '/home/dormitories/my') return const DormitoryTarget();
    if (path == '/home' || path.startsWith('/home/')) {
      return const InboxTarget();
    }
    final uri = Uri.tryParse('https://$trustedHost$raw');
    return uri == null ? const InboxTarget() : ExternalTarget(uri);
  }

  final uri = Uri.tryParse(raw);
  if (uri != null &&
      uri.scheme == 'https' &&
      uri.host.toLowerCase() == trustedHost.toLowerCase() &&
      uri.userInfo.isEmpty) {
    return ExternalTarget(uri);
  }
  return const InboxTarget();
}
