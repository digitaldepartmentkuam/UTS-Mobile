import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/housing_documents_card.dart';
import 'package:flutter_application_1/features/student/documents/presentation/document_screen.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

typedef _Tr = String Function(String ru, String kk, String en);

_Tr _translator(BuildContext context) =>
    (ru, kk, en) => switch (Localizations.localeOf(context).languageCode) {
      'kk' => kk,
      'en' => en,
      _ => ru,
    };

String _categoryLabel(_Tr t, DormitoryCategory? c) => switch (c) {
  DormitoryCategory.men => t('Мужской этаж', 'Ер адамдар қабаты', 'Male floor'),
  DormitoryCategory.women => t(
    'Женский этаж',
    'Әйелдер қабаты',
    'Female floor',
  ),
  DormitoryCategory.international => t(
    'Для иностранных студентов',
    'Шетелдік студенттерге',
    'International students',
  ),
  null => '',
};

String _failureText(_Tr t, HousingFailureKind kind) => switch (kind) {
  HousingFailureKind.network => t(
    'Нет связи с сервером. Проверьте интернет.',
    'Сервермен байланыс жоқ. Интернетті тексеріңіз.',
    'No connection to the server. Check the internet.',
  ),
  HousingFailureKind.unauthorized => t(
    'Сессия истекла. Войдите снова.',
    'Сессия аяқталды. Қайта кіріңіз.',
    'The session has expired. Sign in again.',
  ),
  HousingFailureKind.gateway => t(
    'Раздел пока закрыт для мобильного приложения.',
    'Бөлім мобильді қосымша үшін әзірге жабық.',
    'This section is not open to the mobile app yet.',
  ),
  HousingFailureKind.notStudent => t(
    'Раздел доступен только студентам.',
    'Бөлім тек студенттерге қолжетімді.',
    'This section is for students only.',
  ),
  HousingFailureKind.sexUnknown => t(
    'В анкете не указан пол, поэтому выбрать комнату нельзя. Обратитесь в деканат.',
    'Сауалнамада жыныс көрсетілмеген, сондықтан бөлме таңдау мүмкін емес. Деканатқа хабарласыңыз.',
    'Your sex is not on your record, so you cannot choose a room. Contact the dean\'s office.',
  ),
  HousingFailureKind.alreadyResiding => t(
    'Вы уже живёте в общежитии.',
    'Сіз жатақханада тұрасыз.',
    'You already live in the dormitory.',
  ),
  HousingFailureKind.categoryMismatch => t(
    'Эта комната вам не подходит.',
    'Бұл бөлме сізге сәйкес келмейді.',
    'This room is not available to you.',
  ),
  HousingFailureKind.facultyMismatch => t(
    'Этот этаж закреплён за другим факультетом. Выберите другую комнату.',
    'Бұл қабат басқа факультетке бекітілген. Басқа бөлмені таңдаңыз.',
    'This floor is kept for another faculty. Choose another room.',
  ),
  HousingFailureKind.bedTaken => t(
    'На это место уже заселили студента. Выберите другое.',
    'Бұл орынға студент қоныстанды. Басқасын таңдаңыз.',
    'A student has already moved into this place. Choose another one.',
  ),
  HousingFailureKind.roomFull => t(
    'В этой комнате уже нет свободных мест. Выберите другую.',
    'Бұл бөлмеде бос орын қалмады. Басқасын таңдаңыз.',
    'This room has no free places left. Choose another one.',
  ),
  HousingFailureKind.race => t(
    'Выбор уже меняется. Обновите страницу.',
    'Таңдау өзгеріп жатыр. Бетті жаңартыңыз.',
    'Your choice is already changing. Refresh the page.',
  ),
  HousingFailureKind.roomSexMismatch => t(
    'Эта комната вам не подходит. Выберите другую.',
    'Бұл бөлме сізге сәйкес келмейді. Басқасын таңдаңыз.',
    'This room is not available to you. Choose another one.',
  ),
  HousingFailureKind.noWish => t(
    'Активной заявки нет.',
    'Белсенді өтініш жоқ.',
    'There is no active application.',
  ),
  HousingFailureKind.identityRequired => t(
    'Сначала приложите удостоверение личности.',
    'Алдымен жеке куәлікті тіркеңіз.',
    'Attach your identity document first.',
  ),
  HousingFailureKind.unavailable => t(
    'Сервис временно недоступен. Попробуйте позже.',
    'Сервис уақытша қолжетімсіз. Кейінірек көріңіз.',
    'The service is temporarily unavailable. Try later.',
  ),
};

/// What to tell the student about [failure]: for a room of the other sex the
/// server's own words come first, as the server is the one who decided.
String _failureMessage(BuildContext context, _Tr t, HousingFailure failure) {
  if (failure.kind == HousingFailureKind.roomSexMismatch) {
    final message = failure.message?.trim();
    return message != null && message.isNotEmpty
        ? message
        : AppLocalizations.of(context)!.housingRoomSexMismatch;
  }
  return _failureText(t, failure.kind);
}

String _fitLabel(AppLocalizations l, RoomFitLevel level) => switch (level) {
  RoomFitLevel.high => l.housingFitHigh,
  RoomFitLevel.medium => l.housingFitMedium,
  RoomFitLevel.low => l.housingFitLow,
  RoomFitLevel.empty => l.housingFitEmpty,
};

(Color, Color) _fitColors(RoomFitLevel level) => switch (level) {
  RoomFitLevel.high => (AppColors.success, AppColors.successContainer),
  RoomFitLevel.medium => (AppColors.warningText, AppColors.warningContainer),
  RoomFitLevel.low => (AppColors.error, AppColors.errorContainer),
  RoomFitLevel.empty => (AppColors.textSecondary, AppColors.disabledSurface),
};

/// Why the room scores as it does, from the server's counts only (no names).
/// Null when there is nothing to say.
String? _fitReason(AppLocalizations l, RoomFit fit) {
  if (fit.emptyRoom) return l.housingFitWhyEmpty;
  final b = fit.breakdown;
  if (b == null || b.roommates <= 0) return null;
  final others = b.roommates - b.sameDepartment - b.sameFaculty;
  final parts = [
    if (b.sameDepartment > 0) l.housingFitWhyDepartment(b.sameDepartment),
    if (b.sameFaculty > 0) l.housingFitWhyFaculty(b.sameFaculty),
    if (others > 0) l.housingFitWhyOther(others),
    if (b.courseNear >= b.roommates)
      l.housingFitCourseAll
    else if (b.courseNear <= 0)
      l.housingFitCourseNone
    else
      l.housingFitCourseSome(b.courseNear, b.roommates),
  ];
  final text = parts.join(', ');
  return text[0].toUpperCase() + text.substring(1);
}

/// The coloured mark of a room's fit: the level in words, the score beside it.
class _FitBadge extends StatelessWidget {
  const _FitBadge({required this.fit});

  final RoomFit fit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final (color, background) = _fitColors(fit.level);
    return Container(
      key: Key('housing-fit-${fit.level.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _fitLabel(l, fit.level),
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          // An empty room's 50 is neutral, not a measure: no number for it.
          if (!fit.emptyRoom) ...[
            const SizedBox(width: 5),
            Text(
              l.housingFitScore(fit.score),
              style: TextStyle(color: color, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

String _when(BuildContext context, DateTime utc) => DateFormat(
  'd MMMM y, HH:mm',
  Localizations.localeOf(context).toLanguageTag(),
).format(utc.toLocal());

class StudentDormitoryScreen extends ConsumerStatefulWidget {
  const StudentDormitoryScreen({super.key});

  @override
  ConsumerState<StudentDormitoryScreen> createState() =>
      _StudentDormitoryScreenState();
}

class _StudentDormitoryScreenState
    extends ConsumerState<StudentDormitoryScreen> {
  final _rooms = GlobalKey<_RoomChooserState>();

  void _showRooms() => _rooms.currentState?.show();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = _translator(context);
    final housing = ref.watch(myHousingProvider);

    Future<void> refresh() async {
      ref.invalidate(myHousingProvider);
      ref.invalidate(housingRoomsProvider);
      try {
        await ref.read(myHousingProvider.future);
      } catch (_) {}
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l10n.dormitoryTitle)),
      body: housing.when(
        skipLoadingOnRefresh: false,
        loading: () => const AppStateView.loading(),
        error: (error, _) => AppStateView(
          icon: Icons.cloud_off_outlined,
          title: t(
            'Не удалось загрузить данные',
            'Деректерді жүктеу мүмкін болмады',
            'Could not load data',
          ),
          description: error is HousingFailure
              ? _failureText(t, error.kind)
              : null,
          tone: AppStateTone.error,
          actionLabel: l10n.retry,
          onAction: refresh,
        ),
        data: (my) => RefreshIndicator(
          onRefresh: refresh,
          // Not a lazy list: the button of the application scrolls to the rooms.
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              FloatingGlassDock.clearance(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (my.residence case final residence?) ...[
                  _ResidenceCard(residence: residence, t: t),
                  if (my.history.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _StatusCard(my: my, t: t),
                  ],
                ] else if (my.categories.isEmpty)
                  StudentGlassCard(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(
                        t(
                          'Выбор комнаты недоступен',
                          'Бөлме таңдау қолжетімсіз',
                          'Choosing a room is unavailable',
                        ),
                      ),
                      subtitle: Text(
                        _failureText(t, HousingFailureKind.sexUnknown),
                      ),
                    ),
                  )
                else ...[
                  if (my.wish case final wish?) ...[
                    _WishCard(
                      wish: wish,
                      t: t,
                      showDetails: my.history.isEmpty,
                      onChooseRoom: _showRooms,
                    ),
                    const SizedBox(height: 12),
                  ] else if (my.history.firstOrNull case final event?
                      when event.kind == HousingEventKind.rejected) ...[
                    _RefusalCard(event: event, t: t, onChooseRoom: _showRooms),
                    const SizedBox(height: 12),
                  ],
                  _RoomChooser(key: _rooms, my: my, t: t),
                  if (my.history.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _StatusCard(my: my, t: t),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceLines extends StatelessWidget {
  const _PlaceLines({required this.place, required this.t});

  final HousingPlace place;
  final _Tr t;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      (t('Корпус', 'Корпус', 'Building'), place.buildingName),
      if (place.address.isNotEmpty)
        (t('Адрес', 'Мекенжай', 'Address'), place.address),
      (t('Этаж', 'Қабат', 'Floor'), '${place.floorNumber}'),
      if (place.category != null)
        (t('Отделение', 'Бөлім', 'Section'), _categoryLabel(t, place.category)),
      (t('Комната', 'Бөлме', 'Room'), place.roomNumber),
      (t('Место', 'Орын', 'Bed'), '${place.bedNumber}'),
    ];
    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    label,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _ResidenceCard extends StatelessWidget {
  const _ResidenceCard({required this.residence, required this.t});

  final HousingResidence residence;
  final _Tr t;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    key: const Key('housing-residence'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            icon: Icons.home_outlined,
            color: AppColors.success,
            text: t(
              'Вы проживаете в общежитии',
              'Сіз жатақханада тұрасыз',
              'You live in the dormitory',
            ),
          ),
          const SizedBox(height: 12),
          _PlaceLines(place: residence.place, t: t),
          const SizedBox(height: 8),
          Text(
            '${t('Заселение', 'Қоныстану', 'Checked in')}: ${_when(context, residence.checkedInUtc)}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
}

/// Why the application was refused, with what the warden wrote; null for other steps.
String? _refusalText(_Tr t, HousingEvent event) {
  if (event.kind != HousingEventKind.rejected) return null;
  final reason = switch (event.reasonCode) {
    'FalseData' => t(
      'Недостоверные документы или сведения',
      'Құжаттар немесе мәліметтер дұрыс емес',
      'The documents or data are not true',
    ),
    'DocumentsUnfit' => t(
      'Документы не соответствуют требованиям',
      'Құжаттар талаптарға сәйкес емес',
      'The documents do not meet the requirements',
    ),
    'NoConsent' => t(
      'Нет согласия на доступ к персональным данным',
      'Дербес деректерге қол жеткізуге келісім жоқ',
      'No consent to access personal data',
    ),
    'NoPlaces' => t(
      'Нет свободного места в общежитии',
      'Жатақханада бос орын жоқ',
      'No free place in the dormitory',
    ),
    // Offered for a day in December 2026; an old refusal may have one.
    'NoGrounds' => t(
      'Нет оснований для предоставления места',
      'Орын беруге негіз жоқ',
      'No grounds for a place',
    ),
    'MissingDocuments' => t(
      'Не хватает документов или данных',
      'Құжаттар немесе деректер жетіспейді',
      'Documents or data are missing',
    ),
    'PastViolations' => t(
      'Нарушение правил общежития в прошлом',
      'Бұрын жатақхана ережелері бұзылған',
      'Dormitory rules were broken before',
    ),
    // The comment is the reason then.
    'RejectOther' when event.comment != null => null,
    _ => event.reason,
  };
  final parts = [?reason, ?event.comment];
  return parts.isEmpty ? null : parts.join('. ');
}

String _placeText(_Tr t, HousingPlace place) {
  return [
    place.buildingName,
    '${t('этаж', 'қабат', 'floor')} ${place.floorNumber}',
    '${t('комната', 'бөлме', 'room')} ${place.roomNumber}',
    '${t('место', 'орын', 'bed')} ${place.bedNumber}',
  ].join(', ');
}

/// What happened to the application, newest first, like a parcel's tracking. Folded for an
/// applicant: what to do now is said by the application itself.
class _StatusCard extends StatefulWidget {
  const _StatusCard({required this.my, required this.t});

  final MyHousing my;
  final _Tr t;

  @override
  State<_StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<_StatusCard> {
  static const _folded = 4;
  bool _all = false;
  bool _open = false;

  String _title(HousingEventKind kind) {
    final t = widget.t;
    return switch (kind) {
      HousingEventKind.submitted => t(
        'Заявка подана',
        'Өтініш берілді',
        'Application submitted',
      ),
      HousingEventKind.changed => t(
        'Выбрано другое место',
        'Басқа орын таңдалды',
        'Another bed chosen',
      ),
      HousingEventKind.signed => t(
        'Заявление подписано',
        'Өтінішке қол қойылды',
        'Application signed',
      ),
      HousingEventKind.withdrawn => t(
        'Заявка отозвана',
        'Өтініш қайтарып алынды',
        'Application withdrawn',
      ),
      HousingEventKind.rejected => t(
        'В заселении отказано',
        'Қоныстандырудан бас тартылды',
        'Application refused',
      ),
      HousingEventKind.checkedIn => t(
        'Вы заселены',
        'Сіз қоныстандыңыз',
        'You are checked in',
      ),
      HousingEventKind.transferred => t(
        'Вас переселили',
        'Сізді көшірді',
        'You were moved',
      ),
      HousingEventKind.checkedOut => t(
        'Вы выселены',
        'Сіз шығарылдыңыз',
        'You are checked out',
      ),
    };
  }

  Color _currentColor(HousingEventKind kind) => switch (kind) {
    HousingEventKind.checkedIn ||
    HousingEventKind.transferred => AppColors.success,
    HousingEventKind.rejected => AppColors.error,
    _ => AppColors.text,
  };

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final wish = widget.my.wish;
    final events = widget.my.history;
    final shown = _all ? events : events.take(_folded).toList();
    final resident = widget.my.residence != null;
    return StudentGlassCard(
      key: const Key('housing-status'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (resident)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _CardTitle(
                icon: Icons.route_outlined,
                color: AppColors.primary,
                text: t(
                  'Статус заявки',
                  'Өтініш мәртебесі',
                  'Application status',
                ),
              ),
            )
          else
            HousingFoldHeader(
              key: const Key('housing-status-toggle'),
              icon: Icons.history,
              title: t(
                'История заявки',
                'Өтініш тарихы',
                'Application history',
              ),
              open: _open,
              onTap: () => setState(() => _open = !_open),
            ),
          HousingFoldBody(
            open: resident || _open,
            builder: (context) => Padding(
              padding: EdgeInsets.fromLTRB(16, resident ? 16 : 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (wish?.paper.number case final number?) ...[
                    Text(
                      '${t('Заявление', 'Өтініш', 'Application')} № $number',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (final (index, event) in shown.indexed)
                    _StatusStep(
                      icon: event.kind == HousingEventKind.rejected
                          ? Icons.close
                          : Icons.check,
                      color: wish == null && index == 0
                          ? _currentColor(event.kind)
                          : null,
                      title: _title(event.kind),
                      note: _refusalText(t, event),
                      // The application names the building only, not the bed.
                      place: event.kind == HousingEventKind.signed
                          ? null
                          : _placeText(t, event.place),
                      time: _when(context, event.at),
                      last: index == shown.length - 1,
                    ),
                  if (events.length > _folded)
                    TextButton(
                      key: const Key('housing-status-all'),
                      onPressed: () => setState(() => _all = !_all),
                      child: Text(
                        _all
                            ? t('Свернуть', 'Жинау', 'Show less')
                            : t('Показать всё', 'Барлығын көрсету', 'Show all'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One step of the status line. [color] marks the step the application is at now;
/// the steps already behind it are muted.
class _StatusStep extends StatelessWidget {
  const _StatusStep({
    required this.icon,
    required this.title,
    this.color,
    this.note,
    this.place,
    this.time,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final Color? color;
  final String? note;
  final String? place;
  final String? time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final mark = color ?? AppColors.textSecondary;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: mark, width: 1.5),
                ),
                child: Icon(icon, size: 16, color: mark),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: color ?? AppColors.outline,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4, bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color ?? AppColors.text,
                      fontWeight: color == null
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                  if (note case final note?) ...[
                    const SizedBox(height: 2),
                    Text(note),
                  ],
                  if (place case final place?) ...[
                    const SizedBox(height: 2),
                    Text(place, style: const TextStyle(fontSize: 13)),
                  ],
                  if (time case final time?) ...[
                    const SizedBox(height: 2),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The student's application. Not a booking: the warden sees it and decides.
class _WishCard extends ConsumerStatefulWidget {
  const _WishCard({
    required this.wish,
    required this.t,
    required this.showDetails,
    required this.onChooseRoom,
  });

  final HousingWish wish;
  final _Tr t;

  /// The server sends no history, so the number and the date are said here.
  final bool showDetails;
  final VoidCallback onChooseRoom;

  @override
  ConsumerState<_WishCard> createState() => _WishCardState();
}

class _WishCardState extends ConsumerState<_WishCard>
    with HousingUploads<_WishCard> {
  bool _busy = false;

  /// The document is signed in «Документы»; what came of it is asked on return.
  Future<void> _sign(String documentId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DocumentScreen(id: documentId)),
    );
    if (mounted) ref.invalidate(myHousingProvider);
  }

  Future<void> _prepare() async {
    setState(() => _busy = true);
    final failure = await ref.read(myHousingProvider.notifier).preparePaper();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_failureText(widget.t, failure.kind))),
    );
  }

  /// The one thing to do now, as the main button. Null: nothing is asked of the student.
  _Action? _action() {
    final t = widget.t;
    final wish = widget.wish;
    final paper = wish.paper;
    final documentId = paper.documentId;
    if (!wish.stillFree || !wish.stillSuitable) {
      return _Action(
        key: const Key('housing-choose-again'),
        icon: Icons.bed_outlined,
        label: t('Выбрать комнату', 'Бөлме таңдау', 'Choose a room'),
        run: widget.onChooseRoom,
      );
    }
    if (paper.canSign) {
      return _Action(
        key: const Key('housing-sign'),
        icon: Icons.draw_outlined,
        label: t(
          'Подписать заявление',
          'Өтінішке қол қою',
          'Sign the application',
        ),
        run: () => _sign(documentId!),
      );
    }
    if (paper.canPrepare) {
      // The application lists what is attached, so the documents come first.
      if (paper.documents?.readyToApply == false) {
        return _Action(
          key: const Key('housing-add-identity'),
          icon: Icons.upload_file_outlined,
          label: t(
            'Загрузить удостоверение',
            'Куәлікті жүктеу',
            'Upload the identity document',
          ),
          run: () => addDocument(HousingItem.identity, t),
        );
      }
      return _Action(
        key: const Key('housing-prepare'),
        icon: Icons.description_outlined,
        label: paper.state == HousingPaperState.closed
            ? t(
                'Оформить заявление заново',
                'Өтінішті қайта рәсімдеу',
                'Make the application anew',
              )
            : t(
                'Оформить заявление',
                'Өтінішті рәсімдеу',
                'Make the application',
              ),
        run: _prepare,
      );
    }
    if (documentId == null) return null;
    return _Action(
      key: const Key('housing-open-paper'),
      icon: Icons.description_outlined,
      label: t('Открыть заявление', 'Өтінішті ашу', 'Open the application'),
      run: () => _sign(documentId),
      quiet: true,
    );
  }

  /// Where the application stands, in a sentence; true when something went wrong.
  (String, bool) _message() {
    final t = widget.t;
    final wish = widget.wish;
    final paper = wish.paper;
    final documents = paper.documents;
    if (!wish.stillFree) {
      return (
        t(
          'На это место уже заселили другого студента. Выберите другую комнату ниже.',
          'Бұл орынға басқа студент қоныстанды. Төменнен басқа бөлме таңдаңыз.',
          'Another student has moved into this place. Choose another room below.',
        ),
        true,
      );
    }
    if (!wish.stillSuitable) {
      return (
        t(
          'Этот этаж закрепили за другим факультетом. Выберите другую комнату ниже.',
          'Бұл қабат басқа факультетке бекітілді. Төменнен басқа бөлме таңдаңыз.',
          'This floor is now kept for another faculty. Choose another room below.',
        ),
        true,
      );
    }
    if (paper.canPrepare && documents?.readyToApply == false) {
      return (
        t(
          'Приложите удостоверение личности, чтобы оформить заявление.',
          'Өтінішті рәсімдеу үшін жеке куәлікті тіркеңіз.',
          'Attach your identity document to make the application.',
        ),
        false,
      );
    }
    switch (paper.state) {
      case HousingPaperState.missing:
        final more =
            documents != null &&
            [
              documents.benefit,
              documents.medical,
              documents.receipt,
            ].any((d) => d == null || d == HousingDocumentState.missing);
        return (
          more
              ? t(
                  'Сначала приложите остальные документы, если они есть: в заявлении будет их список.',
                  'Алдымен қалған құжаттарды, бар болса, тіркеңіз: өтініште олардың тізімі болады.',
                  'First attach the other documents, if you have them: the application will list them.',
                )
              : t(
                  'Оформите заявление, затем подпишите его.',
                  'Өтінішті рәсімдеп, оған қол қойыңыз.',
                  'Make the application, then sign it.',
                ),
          false,
        );
      case HousingPaperState.problem:
        return (
          t(
            'Заявление не удалось оформить. Попробуйте снова.',
            'Өтінішті рәсімдеу мүмкін болмады. Қайталап көріңіз.',
            'The application could not be made. Try again.',
          ),
          true,
        );
      case HousingPaperState.closed:
        return (
          t(
            'Заявление отклонено или отозвано. Ваш выбор места сохранился, оформите заявление заново.',
            'Өтініш қабылданбады немесе қайтарып алынды. Таңдаған орныңыз сақталды, өтінішті қайта рәсімдеңіз.',
            'The application was refused or withdrawn. Your choice of a bed is kept; make the application anew.',
          ),
          true,
        );
      case HousingPaperState.preparing:
        return (
          t(
            'Заявление готовится. Когда будет готово, его нужно подписать.',
            'Өтініш дайындалуда. Дайын болғанда оған қол қою керек.',
            'The application is being prepared. You will need to sign it when it is ready.',
          ),
          false,
        );
      case HousingPaperState.unsigned:
        return (
          t(
            'Заявление готово, осталась ваша подпись.',
            'Өтініш дайын, сіздің қолыңыз ғана қалды.',
            'The application is ready and waits for your signature.',
          ),
          false,
        );
      case HousingPaperState.approving:
        return (
          t(
            'Вы подписали заявление, его согласовывают. От вас сейчас ничего не нужно.',
            'Сіз өтінішке қол қойдыңыз, ол келісілуде. Қазір сізден ештеңе қажет емес.',
            'You have signed it, others are approving it. Nothing is needed from you now.',
          ),
          false,
        );
      case HousingPaperState.none ||
          HousingPaperState.signed ||
          HousingPaperState.onPaper:
        final waiting = t(
          'Заявка на рассмотрении у коменданта.',
          'Өтінішті комендант қарап жатыр.',
          'The warden is considering the application.',
        );
        final medical = documents?.medical == HousingDocumentState.missing;
        final receipt = documents?.receipt == HousingDocumentState.missing;
        final ask = switch ((medical, receipt)) {
          (true, true) => t(
            'До заселения загрузите справку и квитанцию.',
            'Қоныстанғанға дейін анықтама мен түбіртекті жүктеңіз.',
            'Upload the certificate and the receipt before check-in.',
          ),
          (true, false) => t(
            'До заселения загрузите справку.',
            'Қоныстанғанға дейін анықтаманы жүктеңіз.',
            'Upload the certificate before check-in.',
          ),
          (false, true) => t(
            'До заселения загрузите квитанцию.',
            'Қоныстанғанға дейін түбіртекті жүктеңіз.',
            'Upload the receipt before check-in.',
          ),
          _ => null,
        };
        return ([waiting, ?ask].join(' '), false);
    }
  }

  /// The way of the application and the step it is at.
  (List<String>, int) _way() {
    final t = widget.t;
    final paper = widget.wish.paper;
    final warden = t('Комендант', 'Комендант', 'Warden');
    final checkIn = t('Заселение', 'Қоныстану', 'Check-in');
    // Nothing is signed in the app: the paper steps would only confuse.
    if (paper.state == HousingPaperState.none ||
        paper.state == HousingPaperState.onPaper) {
      return ([t('Заявка', 'Өтініш', 'Application'), warden, checkIn], 1);
    }
    final step = switch (paper.state) {
      HousingPaperState.missing || HousingPaperState.problem => 0,
      HousingPaperState.closed =>
        paper.documents?.readyToApply == false ? 0 : 1,
      HousingPaperState.preparing || HousingPaperState.unsigned => 1,
      _ => 2,
    };
    return (
      [
        paper.documents == null
            ? t('Заявление', 'Өтініш', 'Application')
            : t('Документы', 'Құжаттар', 'Documents'),
        t('Подпись', 'Қол қою', 'Signature'),
        paper.state == HousingPaperState.approving
            ? t('Согласование', 'Келісу', 'Approval')
            : warden,
        checkIn,
      ],
      step,
    );
  }

  Future<void> _withdraw() async {
    final t = widget.t;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          t(
            'Отозвать заявку?',
            'Өтінішті қайтарып аласыз ба?',
            'Withdraw your application?',
          ),
        ),
        content: Text(
          t(
            'Без заявки вас не смогут заселить. Подать новую можно в любой момент.',
            'Өтінішсіз сізді қоныстандыра алмайды. Жаңасын кез келген уақытта беруге болады.',
            'You cannot be checked in without an application. You can submit a new one at any time.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('Нет', 'Жоқ', 'No')),
          ),
          FilledButton(
            key: const Key('housing-confirm-withdraw'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(t('Отозвать', 'Қайтарып алу', 'Withdraw')),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _busy = true);
    final failure = await ref.read(myHousingProvider.notifier).withdraw();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? t(
                  'Заявка отозвана',
                  'Өтініш қайтарып алынды',
                  'Application withdrawn',
                )
              : _failureText(t, failure.kind),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final wish = widget.wish;
    final stands = wish.stillFree && wish.stillSuitable;
    final (message, wrong) = _message();
    final (steps, current) = _way();
    final action = _action();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudentGlassCard(
          key: const Key('housing-wish'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _CardTitle(
                        icon: Icons.star_outline,
                        color: AppColors.primary,
                        text: t(
                          'Ваша заявка',
                          'Сіздің өтінішіңіз',
                          'Your application',
                        ),
                      ),
                    ),
                    PopupMenuButton<void>(
                      key: const Key('housing-menu'),
                      enabled: !_busy,
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.primary,
                      ),
                      color: AppColors.surface,
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          key: const Key('housing-withdraw'),
                          onTap: _withdraw,
                          child: Text(
                            t(
                              'Отозвать заявку',
                              'Өтінішті қайтарып алу',
                              'Withdraw application',
                            ),
                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  _placeText(t, wish.place),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (stands)
                  Text(
                    t(
                      'При заселении место назначит комендант.',
                      'Қоныстанғанда орынды комендант тағайындайды.',
                      'The warden assigns your bed at check-in.',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                if (widget.showDetails)
                  Text(
                    [
                      if (wish.paper.number case final number?)
                        '${t('Заявление', 'Өтініш', 'Application')} № $number',
                      '${t('Выбрано', 'Таңдалды', 'Chosen')}: ${_when(context, wish.chosenAtUtc)}',
                    ].join('\n'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                if (stands) ...[
                  const SizedBox(height: 14),
                  _Steps(names: steps, current: current, wrong: wrong),
                ],
                const SizedBox(height: 12),
                _MessageBox(
                  lines: [?wish.paper.problem, message],
                  color: wrong ? AppColors.warningText : AppColors.primaryText,
                  background: wrong
                      ? AppColors.warningContainer
                      : AppColors.primaryContainer,
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  _ActionButton(
                    action: action,
                    busy: _busy || sending == HousingItem.identity,
                    enabled: sending == null,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (wish.paper.documents case final documents?) ...[
          const SizedBox(height: 12),
          HousingDocumentsCard(
            documents: documents,
            t: t,
            sending: sending,
            onAdd: (item) => addDocument(item, t),
          ),
        ],
      ],
    );
  }
}

class _Action {
  const _Action({
    required this.key,
    required this.icon,
    required this.label,
    required this.run,
    this.quiet = false,
  });

  final Key key;
  final IconData icon;
  final String label;
  final VoidCallback run;

  /// Possible, but not asked of the student.
  final bool quiet;
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    this.busy = false,
    this.enabled = true,
  });

  final _Action action;
  final bool busy;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final onPressed = busy || !enabled ? null : action.run;
    final icon = busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(action.icon);
    final label = Text(action.label);
    return SizedBox(
      width: double.infinity,
      child: action.quiet
          ? OutlinedButton.icon(
              key: action.key,
              onPressed: onPressed,
              icon: icon,
              label: label,
            )
          : FilledButton.icon(
              key: action.key,
              onPressed: onPressed,
              icon: icon,
              label: label,
            ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({
    required this.lines,
    required this.color,
    required this.background,
  });

  final List<String> lines;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        for (final line in lines) Text(line, style: TextStyle(color: color)),
      ],
    ),
  );
}

/// The way of the application in one line: done, the step it is at, still ahead.
class _Steps extends StatelessWidget {
  const _Steps({
    required this.names,
    required this.current,
    required this.wrong,
  });

  final List<String> names;
  final int current;
  final bool wrong;

  @override
  Widget build(BuildContext context) => Row(
    key: Key('housing-step-$current'),
    children: [
      for (final (index, name) in names.indexed)
        Expanded(child: _step(index, name)),
    ],
  );

  Widget _step(int index, String name) {
    final here = index == current;
    final done = index < current;
    final color = wrong ? AppColors.warningText : AppColors.primary;
    return Semantics(
      selected: here,
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? AppColors.success
                  : here
                  ? color
                  : AppColors.subtleSurface,
            ),
            child: done || here && wrong
                ? Icon(
                    done ? Icons.check : Icons.priority_high,
                    size: 15,
                    color: AppColors.onPrimary,
                  )
                : Text(
                    '${index + 1}',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      color: here
                          ? AppColors.onPrimary
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: TextStyle(
                  color: here ? color : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: here ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The warden refused: there is no application any more, so why it was and the way on.
class _RefusalCard extends StatelessWidget {
  const _RefusalCard({
    required this.event,
    required this.t,
    required this.onChooseRoom,
  });

  final HousingEvent event;
  final _Tr t;
  final VoidCallback onChooseRoom;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    key: const Key('housing-refusal'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            icon: Icons.cancel_outlined,
            color: AppColors.error,
            text: t(
              'В заселении отказано',
              'Қоныстандырудан бас тартылды',
              'Application refused',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _placeText(t, event.place),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            _when(context, event.at),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if (_refusalText(t, event) case final reason?) ...[
            const SizedBox(height: 12),
            _MessageBox(
              lines: [reason],
              color: AppColors.error,
              background: AppColors.errorContainer,
            ),
          ],
          const SizedBox(height: 12),
          _ActionButton(
            action: _Action(
              key: const Key('housing-choose-again'),
              icon: Icons.bed_outlined,
              label: t('Выбрать комнату', 'Бөлме таңдау', 'Choose a room'),
              run: onChooseRoom,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoomChooser extends ConsumerStatefulWidget {
  const _RoomChooser({super.key, required this.my, required this.t});

  final MyHousing my;
  final _Tr t;

  @override
  ConsumerState<_RoomChooser> createState() => _RoomChooserState();
}

class _RoomChooserState extends ConsumerState<_RoomChooser> {
  int _building = 0;
  late bool _unfolded = _needed(widget.my);
  bool _scrollWhenOpen = false;

  /// There is no standing application, so a room has to be chosen.
  static bool _needed(MyHousing my) => switch (my.wish) {
    final wish? => !wish.stillFree || !wish.stillSuitable,
    null => true,
  };

  @override
  void didUpdateWidget(_RoomChooser old) {
    super.didUpdateWidget(old);
    final needed = _needed(widget.my);
    if (needed != _needed(old.my)) _unfolded = needed;
  }

  /// Unfolds the rooms and scrolls to them.
  void show() {
    // While they unfold there is nowhere to scroll to yet.
    if (!_unfolded && !MediaQuery.disableAnimationsOf(context)) {
      _scrollWhenOpen = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollHere());
    }
    setState(() => _unfolded = true);
  }

  void _unfoldingDone() {
    if (!_scrollWhenOpen) return;
    _scrollWhenOpen = false;
    _scrollHere();
  }

  void _scrollHere() {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> _open(BuildingRoomOptions building, RoomOption room) async {
    final t = widget.t;
    final chosen = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _RoomSheet(room: room, building: building, t: t),
        ),
      ),
    );
    if (chosen == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t('Заявка подана', 'Өтініш берілді', 'Application submitted'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    // Folded rooms are not even asked for.
    final rooms = _unfolded ? ref.watch(housingRoomsProvider) : null;
    final intro =
        '${t('Заселяют только по заявке.', 'Тек өтініш бойынша қоныстандырады.', 'Places are given only by application.')} '
        '${t('Показаны только подходящие вам этажи', 'Тек сізге сәйкес қабаттар көрсетілген', 'Only floors that suit you are shown')}: '
        '${widget.my.categories.map((c) => _categoryLabel(t, c).toLowerCase()).join(', ')}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudentGlassCard(
          child: widget.my.wish == null
              ? ListTile(
                  leading: const Icon(Icons.travel_explore_outlined),
                  title: Text(
                    t(
                      'Подайте заявку: выберите комнату',
                      'Өтініш беріңіз: бөлме таңдаңыз',
                      'Apply for a place: choose a room',
                    ),
                  ),
                  subtitle: Text(intro),
                )
              : HousingFoldHeader(
                  key: const Key('housing-rooms-toggle'),
                  icon: Icons.bed_outlined,
                  title: t(
                    'Выбрать другую комнату',
                    'Басқа бөлме таңдау',
                    'Choose another room',
                  ),
                  open: _unfolded,
                  onTap: () => setState(() => _unfolded = !_unfolded),
                ),
        ),
        HousingFoldBody(
          open: rooms != null,
          onEnd: _unfoldingDone,
          builder: (context) => Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _rooms(rooms!),
          ),
        ),
      ],
    );
  }

  Widget _rooms(AsyncValue<List<BuildingRoomOptions>> rooms) {
    final t = widget.t;
    return rooms.when(
      skipLoadingOnRefresh: false,
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => AppStateView(
        icon: Icons.cloud_off_outlined,
        title: error is HousingFailure
            ? _failureMessage(context, t, error)
            : t(
                'Не удалось загрузить комнаты',
                'Бөлмелерді жүктеу мүмкін болмады',
                'Could not load rooms',
              ),
        tone: AppStateTone.error,
        actionLabel: AppLocalizations.of(context)!.retry,
        onAction: () => ref.invalidate(housingRoomsProvider),
        scrollable: false,
      ),
      data: (buildings) {
        final withRooms = buildings.where((b) => b.rooms.isNotEmpty).toList();
        if (withRooms.isEmpty) {
          return AppStateView(
            icon: Icons.bed_outlined,
            title: t('Свободных мест нет', 'Бос орын жоқ', 'No free places'),
            scrollable: false,
          );
        }
        final index = _building.clamp(0, withRooms.length - 1);
        final building = withRooms[index];
        final byFloor = <int, List<RoomOption>>{};
        for (final room in building.rooms) {
          byFloor.putIfAbsent(room.floorNumber, () => []).add(room);
        }
        final floors = byFloor.keys.toList()..sort();
        // Floors kept for the student's faculty first, then those open to everybody. With no kept
        // floor in the building (or an older server) there is one list and no headings.
        final mine = floors.where((f) => byFloor[f]!.first.myFaculty).toList();
        final open = floors.where((f) => !byFloor[f]!.first.myFaculty).toList();
        // The server ranks rooms best first; its top great fits are the recommendation.
        final recommended = building.rooms
            .where((r) => r.fit?.recommended ?? false)
            .take(3)
            .toList();
        final l = AppLocalizations.of(context)!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (withRooms.length > 1) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < withRooms.length; i++)
                    ChoiceChip(
                      label: Text(withRooms[i].name),
                      selected: i == index,
                      onSelected: (_) => setState(() => _building = i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                [
                  building.name,
                  if (building.address.isNotEmpty) building.address,
                ].join(' · '),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            if (recommended.isNotEmpty) ...[
              StudentGlassCard(
                key: const Key('housing-recommended'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_outlined,
                            color: AppColors.success,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.housingFitRecommended,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  l.housingFitRecommendedHint,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final room in recommended)
                      _RoomRow(
                        room: room,
                        t: t,
                        showFloor: true,
                        keyPrefix: 'housing-recommended-room',
                        onTap: () => _open(building, room),
                      ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (building.rooms.any((r) => r.fit != null))
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  l.housingFitNote,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            for (final (heading, group) in [
              (
                t(
                  'Этажи вашего факультета',
                  'Факультетіңіздің қабаттары',
                  'Floors of your faculty',
                ),
                mine,
              ),
              (t('Общие этажи', 'Ортақ қабаттар', 'Open floors'), open),
            ])
              if (group.isNotEmpty) ...[
                if (mine.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                    child: Text(
                      heading,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                for (final floor in group) ...[
                  _FloorSection(
                    // A new building starts with its floors folded.
                    key: ValueKey('${building.name}-$floor'),
                    floor: floor,
                    rooms: byFloor[floor]!,
                    initiallyExpanded: floors.length == 1,
                    t: t,
                    onRoom: (room) => _open(building, room),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
          ],
        );
      },
    );
  }
}

/// A floor folded into one compact row; unfolds into its rooms.
class _FloorSection extends StatefulWidget {
  const _FloorSection({
    super.key,
    required this.floor,
    required this.rooms,
    required this.initiallyExpanded,
    required this.t,
    required this.onRoom,
  });

  final int floor;
  final List<RoomOption> rooms;
  final bool initiallyExpanded;
  final _Tr t;
  final ValueChanged<RoomOption> onRoom;

  @override
  State<_FloorSection> createState() => _FloorSectionState();
}

class _FloorSectionState extends State<_FloorSection> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final free = widget.rooms.fold(0, (sum, r) => sum + r.freePlaces);
    return StudentGlassCard(
      key: Key('housing-floor-${widget.floor}'),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${widget.floor}',
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${t('Этаж', 'Қабат', 'Floor')} ${widget.floor}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${_categoryLabel(t, widget.rooms.first.category)} · '
                          '${t('комнат', 'бөлме', 'rooms')}: ${widget.rooms.length}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (widget.rooms.first.faculties.isNotEmpty)
                          Text(
                            widget.rooms.first.faculties.join(', '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _Pill(
                    text: '$free ${t('мест', 'орын', 'free')}',
                    color: AppColors.success,
                    background: AppColors.successContainer,
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.expand_more,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const Divider(height: 1, color: AppColors.divider),
                      for (final room in widget.rooms)
                        _RoomRow(
                          room: room,
                          t: t,
                          onTap: () => widget.onRoom(room),
                        ),
                      const SizedBox(height: 4),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.t,
    required this.onTap,
    this.showFloor = false,
    this.keyPrefix = 'housing-room',
  });

  final RoomOption room;
  final _Tr t;
  final VoidCallback onTap;
  final bool showFloor;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final fit = room.fit;
    final reason = fit == null
        ? null
        : _fitReason(AppLocalizations.of(context)!, fit);
    return InkWell(
      key: Key('$keyPrefix-${room.roomNumber}-${room.floorNumber}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Icon(
              Icons.meeting_room_outlined,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      '${t('Комната', 'Бөлме', 'Room')} ${room.roomNumber}',
                      if (showFloor)
                        '${t('этаж', 'қабат', 'floor')} ${room.floorNumber}',
                    ].join(' · '),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (fit != null) ...[
                    const SizedBox(height: 4),
                    _FitBadge(fit: fit),
                  ],
                  if (reason != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      reason,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _BedDots(capacity: room.capacity, free: room.freePlaces),
            const SizedBox(width: 8),
            Text(
              '${room.freePlaces}/${room.capacity}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// One dot per bed: free ones in the accent, taken ones muted.
class _BedDots extends StatelessWidget {
  const _BedDots({required this.capacity, required this.free});

  final int capacity;
  final int free;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < capacity.clamp(0, 8); i++)
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(left: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < free ? AppColors.success : AppColors.outline,
          ),
        ),
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

/// The room in detail: its beds, and the choice of one of them.
class _RoomSheet extends ConsumerStatefulWidget {
  const _RoomSheet({
    required this.room,
    required this.building,
    required this.t,
  });

  final RoomOption room;
  final BuildingRoomOptions building;
  final _Tr t;

  @override
  ConsumerState<_RoomSheet> createState() => _RoomSheetState();
}

class _RoomSheetState extends ConsumerState<_RoomSheet> {
  String? _selected;
  bool _busy = false;
  HousingFailure? _failure;

  /// Close the room and show the list again, freshly ranked by the server.
  void _backToRooms() {
    ref.invalidate(housingRoomsProvider);
    Navigator.pop(context);
  }

  Future<void> _choose(BedOption bed) async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    final failure = await ref.read(myHousingProvider.notifier).wish(bed.bedId!);
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _failure = failure;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final details = ref.watch(housingRoomDetailsProvider(widget.room.roomId));
    final card = ref.watch(personCardProvider);
    final accountPhone = ref.watch(
      authStateProvider.select((s) => s.user?.phoneNumber),
    );
    final hasPhone =
        card.asData != null &&
        (card.asData!.value.contacts.phone ?? accountPhone ?? '')
            .trim()
            .isNotEmpty;
    final title = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${t('Комната', 'Бөлме', 'Room')} ${widget.room.roomNumber}',
                  style: title,
                ),
              ),
              IconButton(
                key: const Key('housing-room-close'),
                tooltip: t('Закрыть', 'Жабу', 'Close'),
                onPressed: _busy ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.building.name} · ${t('этаж', 'қабат', 'floor')} ${widget.room.floorNumber} · '
            '${_categoryLabel(t, widget.room.category)}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          details.when(
            skipLoadingOnRefresh: false,
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) {
              // Somebody of the other sex has moved in, or the floor went to another faculty: this room is gone for the student,
              // send them back to a fresh list instead of retrying.
              final elsewhere =
                  error is HousingFailure &&
                  (error.kind == HousingFailureKind.roomSexMismatch ||
                      error.kind == HousingFailureKind.facultyMismatch);
              return AppStateView(
                icon: elsewhere
                    ? Icons.no_meeting_room_outlined
                    : Icons.cloud_off_outlined,
                title: error is HousingFailure
                    ? _failureMessage(context, t, error)
                    : t(
                        'Не удалось загрузить комнату',
                        'Бөлмені жүктеу мүмкін болмады',
                        'Could not load the room',
                      ),
                tone: AppStateTone.error,
                actionLabel: elsewhere
                    ? AppLocalizations.of(context)!.housingChooseAnotherRoom
                    : AppLocalizations.of(context)!.retry,
                onAction: elsewhere
                    ? _backToRooms
                    : () => ref.invalidate(
                        housingRoomDetailsProvider(widget.room.roomId),
                      ),
                scrollable: false,
              );
            },
            data: (room) {
              final selected = room.beds
                  .where((b) => b.bedId != null && b.bedId == _selected)
                  .firstOrNull;
              final fit = room.fit;
              final reason = fit == null
                  ? null
                  : _fitReason(AppLocalizations.of(context)!, fit);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fit != null) ...[
                    _FitBadge(fit: fit),
                    if (reason != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        reason,
                        key: const Key('housing-room-fit-reason'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Text(
                        '${t('Мест в комнате', 'Бөлмедегі орын', 'Beds in the room')}: ${room.beds.length}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      _Pill(
                        text:
                            '${t('свободно', 'бос', 'free')} ${room.freePlaces}',
                        color: AppColors.success,
                        background: AppColors.successContainer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.95,
                    children: [
                      for (final bed in room.beds)
                        _BedTile(
                          bed: bed,
                          selected: bed.bedId != null && bed.bedId == _selected,
                          t: t,
                          onTap: bed.free && !bed.mine && !_busy
                              ? () => setState(() => _selected = bed.bedId)
                              : null,
                        ),
                    ],
                  ),
                  if (_failure case final failure?) ...[
                    const SizedBox(height: 12),
                    Text(
                      _failureMessage(context, t, failure),
                      key: const Key('housing-wish-failure'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                    if (failure.kind == HousingFailureKind.roomSexMismatch ||
                        failure.kind == HousingFailureKind.facultyMismatch)
                      TextButton.icon(
                        key: const Key('housing-back-to-rooms'),
                        onPressed: _backToRooms,
                        icon: const Icon(Icons.arrow_back),
                        label: Text(
                          AppLocalizations.of(context)!
                              .housingChooseAnotherRoom,
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    t(
                      'Заявку можно изменить до заселения. Место назначит комендант.',
                      'Қоныстанғанға дейін өтінішті өзгерте аласыз. Орынды комендант тағайындайды.',
                      'You can change your application before check-in. The warden assigns the bed.',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (card.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(personCardProvider),
                      child: Text(
                        t(
                          'Не удалось проверить телефон. Повторить',
                          'Телефонды тексеру мүмкін болмады. Қайталау',
                          'Could not check your phone number. Retry',
                        ),
                      ),
                    )
                  else if (card.isLoading)
                    const LinearProgressIndicator()
                  else if (!hasPhone)
                    Text(
                      t(
                        'Чтобы отправить заявку, укажите основной номер телефона в разделе «Профиль → Контакты».',
                        'Өтініш жіберу үшін «Профиль → Байланыстар» бөлімінде негізгі телефон нөміріңізді көрсетіңіз.',
                        'To submit your request, add your primary phone number in Profile → Contacts.',
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('housing-choose-bed'),
                      onPressed: selected == null || !hasPhone || _busy
                          ? null
                          : () => _choose(selected),
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Text(
                              selected == null
                                  ? t(
                                      'Выберите место',
                                      'Орынды таңдаңыз',
                                      'Choose a bed',
                                    )
                                  : '${t('Подать заявку · место', 'Өтініш беру · орын', 'Apply · bed')} ${selected.number}',
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({
    required this.bed,
    required this.selected,
    required this.t,
    required this.onTap,
  });

  final BedOption bed;
  final bool selected;
  final _Tr t;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (background, border, foreground) = selected
        ? (AppColors.primary, AppColors.primary, AppColors.onPrimary)
        : bed.mine
        ? (AppColors.primaryContainer, AppColors.primary, AppColors.primaryText)
        : bed.free
        ? (AppColors.successContainer, AppColors.success, AppColors.success)
        : (
            AppColors.disabledSurface,
            AppColors.outline,
            AppColors.textDisabled,
          );
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: selected ? 2 : 1),
      ),
      child: InkWell(
        key: Key('housing-bed-${bed.number}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              bed.free ? Icons.bed_outlined : Icons.bed,
              color: foreground,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              '${bed.number}',
              style: TextStyle(color: foreground, fontWeight: FontWeight.w800),
            ),
            Text(
              !bed.free
                  ? t('занято', 'бос емес', 'taken')
                  : bed.mine
                  ? t('ваш выбор', 'сіздің таңдау', 'your choice')
                  : bed.wishes > 0
                  ? '${t('хотят', 'қалайды', 'wanted')}: ${bed.wishes}'
                  : t('свободно', 'бос', 'free'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: foreground, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
