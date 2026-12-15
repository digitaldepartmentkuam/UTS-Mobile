import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/auth/application/auth_controller.dart';
import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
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
    'Выбранного места нет.',
    'Таңдалған орын жоқ.',
    'There is no chosen place.',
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

class StudentDormitoryScreen extends ConsumerWidget {
  const StudentDormitoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      appBar: UniversalAppBar(
        title: Text(l10n.dormitoryTitle),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: housing.isLoading ? null : refresh,
            icon: const Icon(Icons.refresh, color: AppColors.primary),
          ),
        ],
      ),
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
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              if (my.residence case final residence?)
                _ResidenceCard(residence: residence, t: t)
              else if (my.categories.isEmpty)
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
                  _WishCard(wish: wish, t: t),
                  const SizedBox(height: 16),
                ],
                _RoomChooser(my: my, t: t),
              ],
            ],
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
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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

/// The bed the student would like. Not a booking: the warden sees it and decides.
class _WishCard extends ConsumerStatefulWidget {
  const _WishCard({required this.wish, required this.t});

  final HousingWish wish;
  final _Tr t;

  @override
  ConsumerState<_WishCard> createState() => _WishCardState();
}

class _WishCardState extends ConsumerState<_WishCard> {
  bool _busy = false;

  Future<void> _withdraw() async {
    final t = widget.t;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          t('Отменить выбор?', 'Таңдауды болдырмау керек пе?', 'Withdraw your choice?'),
        ),
        content: Text(
          t(
            'Комендант больше не увидит, где вы хотели бы жить. Выбрать снова можно в любой момент.',
            'Комендант сіздің қайда тұрғыңыз келетінін көрмейді. Қайта кез келген уақытта таңдауға болады.',
            'The warden will no longer see where you would like to live. You can choose again at any time.',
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
            child: Text(t('Отменить', 'Болдырмау', 'Withdraw')),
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
              ? t('Выбор отменён', 'Таңдау болдырылды', 'Choice withdrawn')
              : _failureText(t, failure.kind),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final wish = widget.wish;
    final (background, foreground, text) = wish.stillFree
        ? (
            AppColors.primaryContainer,
            AppColors.primaryText,
            t(
              'Это пожелание, а не бронь. Комендант увидит ваш выбор и окончательно назначит место при заселении.',
              'Бұл бронь емес, тілек. Комендант таңдауыңызды көріп, қоныстандыру кезінде орынды түпкілікті тағайындайды.',
              'This is a wish, not a booking. The warden sees your choice and assigns the place at check-in.',
            ),
          )
        : (
            AppColors.warningContainer,
            AppColors.warningText,
            t(
              'На это место уже заселили другого студента. Выберите другую комнату ниже.',
              'Бұл орынға басқа студент қоныстанды. Төменнен басқа бөлме таңдаңыз.',
              'Another student has moved into this place. Choose another room below.',
            ),
          );
    return StudentGlassCard(
      key: const Key('housing-wish'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardTitle(
              icon: Icons.star_outline,
              color: AppColors.primary,
              text: t('Ваш выбор', 'Сіздің таңдауыңыз', 'Your choice'),
            ),
            const SizedBox(height: 12),
            _PlaceLines(place: wish.place, t: t),
            const SizedBox(height: 4),
            Text(
              '${t('Выбрано', 'Таңдалды', 'Chosen')}: ${_when(context, wish.chosenAtUtc)}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(text, style: TextStyle(color: foreground)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('housing-withdraw'),
                onPressed: _busy ? null : _withdraw,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close),
                label: Text(t('Отменить выбор', 'Таңдауды болдырмау', 'Withdraw choice')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomChooser extends ConsumerStatefulWidget {
  const _RoomChooser({required this.my, required this.t});

  final MyHousing my;
  final _Tr t;

  @override
  ConsumerState<_RoomChooser> createState() => _RoomChooserState();
}

class _RoomChooserState extends ConsumerState<_RoomChooser> {
  int _building = 0;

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
          child: _RoomSheet(
            room: room,
            building: building,
            t: t,
          ),
        ),
      ),
    );
    if (chosen == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'Выбор сохранён. Место назначит комендант',
              'Таңдау сақталды. Орынды комендант тағайындайды',
              'Choice saved. The warden assigns the place',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final rooms = ref.watch(housingRoomsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudentGlassCard(
          child: ListTile(
            leading: const Icon(Icons.travel_explore_outlined),
            title: Text(
              widget.my.wish == null
                  ? t(
                      'Выберите желаемую комнату',
                      'Қалаған бөлмені таңдаңыз',
                      'Choose the room you want',
                    )
                  : t(
                      'Изменить выбор',
                      'Таңдауды өзгерту',
                      'Change your choice',
                    ),
            ),
            subtitle: Text(
              '${t('Показаны только подходящие вам этажи', 'Тек сізге сәйкес қабаттар көрсетілген', 'Only floors that suit you are shown')}: '
              '${widget.my.categories.map((c) => _categoryLabel(t, c).toLowerCase()).join(', ')}.',
            ),
          ),
        ),
        const SizedBox(height: 16),
        rooms.when(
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
                description: t(
                  'Сейчас на подходящих вам этажах нет свободных мест. Загляните позже.',
                  'Қазір сізге сәйкес қабаттарда бос орын жоқ. Кейінірек қараңыз.',
                  'There are no free places on floors that suit you right now. Check later.',
                ),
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
                    [building.name, if (building.address.isNotEmpty) building.address].join(' · '),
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
                for (final floor in floors) ...[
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
            );
          },
        ),
      ],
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
                        _RoomRow(room: room, t: t, onTap: () => widget.onRoom(room)),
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
          const Icon(Icons.meeting_room_outlined, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    '${t('Комната', 'Бөлме', 'Room')} ${room.roomNumber}',
                    if (showFloor) '${t('этаж', 'қабат', 'floor')} ${room.floorNumber}',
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
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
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
    final failure = await ref
        .read(myHousingProvider.notifier)
        .wish(bed.bedId!);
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
    final accountPhone = ref.watch(authStateProvider.select((s) => s.user?.phoneNumber));
    final hasPhone = card.asData != null &&
        (card.asData!.value.contacts.phone ?? accountPhone ?? '').trim().isNotEmpty;
    final title = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );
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
              // Somebody of the other sex has moved in: this room is gone for the student,
              // send them back to a fresh list instead of retrying.
              final elsewhere = error is HousingFailure &&
                  error.kind == HousingFailureKind.roomSexMismatch;
              return AppStateView(
                icon: elsewhere ? Icons.no_meeting_room_outlined : Icons.cloud_off_outlined,
                title: error is HousingFailure
                    ? _failureMessage(context, t, error)
                    : t('Не удалось загрузить комнату', 'Бөлмені жүктеу мүмкін болмады', 'Could not load the room'),
                tone: AppStateTone.error,
                actionLabel: elsewhere
                    ? AppLocalizations.of(context)!.housingChooseAnotherRoom
                    : AppLocalizations.of(context)!.retry,
                onAction: elsewhere
                    ? _backToRooms
                    : () => ref.invalidate(housingRoomDetailsProvider(widget.room.roomId)),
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
                        text: '${t('свободно', 'бос', 'free')} ${room.freePlaces}',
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
                    if (failure.kind == HousingFailureKind.roomSexMismatch)
                      TextButton.icon(
                        key: const Key('housing-back-to-rooms'),
                        onPressed: _backToRooms,
                        icon: const Icon(Icons.arrow_back),
                        label: Text(
                          AppLocalizations.of(context)!.housingChooseAnotherRoom,
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    t(
                      'Это пожелание, а не бронь: комендант увидит ваш выбор, но место назначает он. Выбор можно изменить в любой момент.',
                      'Бұл бронь емес, тілек: комендант таңдауыңызды көреді, бірақ орынды ол тағайындайды. Таңдауды кез келген уақытта өзгертуге болады.',
                      'This is a wish, not a booking: the warden sees your choice but assigns the place. You can change it at any time.',
                    ),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  if (card.hasError)
                    TextButton(
                      onPressed: () => ref.invalidate(personCardProvider),
                      child: Text(t('Не удалось проверить телефон. Повторить', 'Телефонды тексеру мүмкін болмады. Қайталау', 'Could not check your phone number. Retry')),
                    )
                  else if (card.isLoading)
                    const LinearProgressIndicator()
                  else if (!hasPhone)
                    Text(t(
                      'Чтобы отправить заявку, укажите основной номер телефона в разделе «Профиль → Контакты».',
                      'Өтініш жіберу үшін «Профиль → Байланыстар» бөлімінде негізгі телефон нөміріңізді көрсетіңіз.',
                      'To submit your request, add your primary phone number in Profile → Contacts.',
                    )),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('housing-choose-bed'),
                      onPressed: selected == null || !hasPhone || _busy ? null : () => _choose(selected),
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                            )
                          : Text(
                              selected == null
                                  ? t('Выберите место', 'Орынды таңдаңыз', 'Choose a bed')
                                  : '${t('Хочу жить здесь · место', 'Осында тұрғым келеді · орын', 'I want to live here · bed')} ${selected.number}',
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
        : (AppColors.disabledSurface, AppColors.outline, AppColors.textDisabled);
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
