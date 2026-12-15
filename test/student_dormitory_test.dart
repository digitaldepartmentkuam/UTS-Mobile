import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_student_housing_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/student_dormitory_screen.dart';

import 'package:flutter_application_1/features/student/profile/application/person_card_controller.dart';
import 'package:flutter_application_1/features/student/profile/data/person_card_dto.dart';
import 'package:flutter_application_1/features/student/profile/domain/person_card.dart';

import 'helpers/localized_app.dart';

Map<String, Object?> _place() => {
  'buildingName': 'Корпус №1',
  'address': 'ул. Тестовая, 1',
  'floorNumber': 3,
  'category': 'Men',
  'roomNumber': '12',
  'bedNumber': 2,
};

const _details = RoomDetails(
  roomId: 'enc-room-12',
  buildingName: 'Корпус №1',
  address: 'ул. Тестовая, 1',
  floorNumber: 3,
  category: DormitoryCategory.men,
  roomNumber: '12',
  beds: [
    BedOption(number: 1, free: false),
    BedOption(number: 2, free: true, bedId: 'enc-bed-2', wishes: 2),
    BedOption(number: 3, free: true, bedId: 'enc-bed-3'),
    BedOption(number: 4, free: false),
  ],
);

class _FakeRepo implements StudentHousingRepository {
  _FakeRepo(
    this.state, {
    this.roomsList = const [],
    this.wishFailure,
    this.details = _details,
  });

  MyHousing state;
  final List<BuildingRoomOptions> roomsList;
  final HousingFailure? wishFailure;
  final RoomDetails details;
  final wished = <String>[];
  final opened = <String>[];
  int withdrawals = 0;

  @override
  Future<MyHousing> load() async => state;

  @override
  Future<List<BuildingRoomOptions>> rooms() async => roomsList;

  @override
  Future<RoomDetails> roomDetails(String roomId) async {
    opened.add(roomId);
    return details;
  }

  @override
  Future<MyHousing> wish(String bedId) async {
    if (wishFailure != null) throw wishFailure!;
    wished.add(bedId);
    return state = MyHousing(
      categories: state.categories,
      wish: HousingWish(
        place: decodeHousingPlace(_place()),
        chosenAtUtc: DateTime.utc(2026, 12, 14, 9),
        stillFree: true,
      ),
    );
  }

  @override
  Future<MyHousing> withdraw() async {
    withdrawals++;
    return state = MyHousing(categories: state.categories);
  }
}

const _free = MyHousing(categories: [DormitoryCategory.men]);

RoomOption _room(String number, int floor, {RoomFit? fit}) => RoomOption(
  roomId: 'enc-room-$number',
  floorNumber: floor,
  category: DormitoryCategory.men,
  roomNumber: number,
  capacity: 4,
  freePlaces: 2,
  fit: fit,
);

const _greatFit = RoomFit(
  score: 88,
  level: RoomFitLevel.high,
  emptyRoom: false,
  breakdown: RoomFitBreakdown(
    roommates: 2,
    sameDepartment: 1,
    sameFaculty: 1,
    courseNear: 2,
  ),
);

const _emptyFit = RoomFit(
  score: 50,
  level: RoomFitLevel.empty,
  emptyRoom: true,
  breakdown: RoomFitBreakdown(
    roommates: 0,
    sameDepartment: 0,
    sameFaculty: 0,
    courseNear: 0,
  ),
);

final _oneFloor = [
  BuildingRoomOptions(
    name: 'Корпус №1',
    address: 'ул. Тестовая, 1',
    rooms: [_room('12', 3)],
  ),
];

final _twoFloors = [
  BuildingRoomOptions(
    name: 'Корпус №1',
    address: '',
    rooms: [_room('12', 3), _room('41', 4)],
  ),
];

class _TestCard extends PersonCardController {
  _TestCard(this.phone);
  final String phone;

  @override
  Future<PersonCard> build() async => PersonCardDto.fromJson({
    'contacts': {'phone': phone},
  });
}

Future<_FakeRepo> _pump(WidgetTester tester, _FakeRepo repo, {
  String phone = '77011234567',
}) async {
  final container = ProviderContainer(
    overrides: [
      studentHousingRepositoryProvider.overrideWithValue(repo),
      personCardProvider.overrideWith(() => _TestCard(phone)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    localizedTestApp(
      container: container,
      locale: const Locale('ru'),
      home: const StudentDormitoryScreen(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _openRoomAndPickBed(WidgetTester tester, int bed) async {
  await tester.tap(find.byKey(const Key('housing-room-12-3')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('housing-bed-$bed')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('housing-choose-bed')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('missing contact phone blocks the wish', (tester) async {
    final repo = _FakeRepo(_free, roomsList: _oneFloor);
    await _pump(tester, repo, phone: ' ');
    await tester.tap(find.byKey(const Key('housing-room-12-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('housing-bed-2')));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(find.byKey(const Key('housing-choose-bed')));
    expect(button.onPressed, isNull);
    expect(repo.wished, isEmpty);
  });

  group('decode', () {
    test('my housing with a wish', () {
      final my = decodeMyHousing({
        'categories': ['Men', 'International', 'Unknown'],
        'residence': null,
        'wish': {
          'place': _place(),
          'chosenAtUtc': '2026-12-14T09:00:00Z',
          'stillFree': false,
        },
      });
      expect(my.categories, [
        DormitoryCategory.men,
        DormitoryCategory.international,
      ]);
      expect(my.wish!.place.roomNumber, '12');
      expect(my.wish!.chosenAtUtc, DateTime.utc(2026, 12, 14, 9));
      expect(my.wish!.stillFree, isFalse);
      // A wish holds nothing: the student may still change it.
      expect(my.canChoose, isTrue);
    });

    test('room details: a taken bed has no id; wishes are counted', () {
      final room = decodeRoomDetails({
        'roomID_Enc': 'r',
        'buildingName': 'Корпус №1',
        'address': '',
        'floorNumber': 2,
        'category': 'Women',
        'roomNumber': '201',
        'beds': [
          {'bedID_Enc': 'b1', 'bedNumber': 1, 'free': true, 'wishes': 3, 'mine': true},
          {'bedID_Enc': null, 'bedNumber': 2, 'free': false, 'wishes': 0, 'mine': false},
        ],
      });
      expect(room.category, DormitoryCategory.women);
      expect(room.freePlaces, 1);
      expect(room.beds[0].wishes, 3);
      expect(room.beds[0].mine, isTrue);
      expect(room.beds[1].bedId, isNull);
      expect(room.beds[1].free, isFalse);
    });

    test('room fit: decoded when sent, absent on an older server', () {
      final rooms = decodeRoomOptions([
        {
          'name': 'Корпус №1',
          'address': '',
          'rooms': [
            {
              'roomID_Enc': 'a',
              'floorNumber': 7,
              'category': 'Men',
              'roomNumber': '701',
              'capacity': 4,
              'freePlaces': 1,
              'score': 74,
              'level': 'medium',
              'emptyRoom': false,
              'breakdown': {
                'roommates': 3,
                'sameDepartment': 0,
                'sameFaculty': 2,
                'courseNear': 1,
              },
            },
            {
              'roomID_Enc': 'b',
              'floorNumber': 7,
              'category': 'Men',
              'roomNumber': '702',
              'capacity': 4,
              'freePlaces': 4,
            },
            {
              'roomID_Enc': 'c',
              'floorNumber': 7,
              'category': 'Men',
              'roomNumber': '703',
              'capacity': 4,
              'freePlaces': 4,
              'score': 50,
              'level': 'something-new',
            },
          ],
        },
      ]);
      final fit = rooms[0].rooms[0].fit!;
      expect(fit.score, 74);
      expect(fit.level, RoomFitLevel.medium);
      expect(fit.emptyRoom, isFalse);
      expect(fit.breakdown!.sameFaculty, 2);
      expect(fit.recommended, isFalse);
      // Old server or an unknown level: nothing is shown, nothing breaks.
      expect(rooms[0].rooms[1].fit, isNull);
      expect(rooms[0].rooms[2].fit, isNull);
      // The server's order is kept as sent.
      expect(rooms[0].rooms.map((r) => r.roomNumber), ['701', '702', '703']);
    });

    test('server codes', () {
      expect(
        housingFailureFor(422, 'room_sex_mismatch'),
        HousingFailureKind.roomSexMismatch,
      );
      expect(housingFailureFor(409, 'race'), HousingFailureKind.race);
      expect(housingFailureFor(409, 'bed_taken'), HousingFailureKind.bedTaken);
      expect(housingFailureFor(404, 'no_wish'), HousingFailureKind.noWish);
      expect(
        housingFailureFor(422, 'sex_unknown'),
        HousingFailureKind.sexUnknown,
      );
      expect(housingFailureFor(403, 'not_for_app'), HousingFailureKind.gateway);
      expect(housingFailureFor(500, null), HousingFailureKind.unavailable);
    });
  });

  testWidgets('floors are folded; a tap unfolds the rooms', (tester) async {
    await _pump(tester, _FakeRepo(_free, roomsList: _twoFloors));

    expect(find.text('Этаж 3'), findsOneWidget);
    expect(find.text('Этаж 4'), findsOneWidget);
    expect(find.byKey(const Key('housing-room-12-3')), findsNothing);

    await tester.tap(find.text('Этаж 3'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
    expect(find.byKey(const Key('housing-room-41-4')), findsNothing);
  });

  testWidgets('room → bed → the wish is saved, the chooser stays', (tester) async {
    final repo = await _pump(tester, _FakeRepo(_free, roomsList: _oneFloor));

    expect(find.text('Выберите желаемую комнату'), findsOneWidget);
    expect(find.text('2/4'), findsOneWidget);

    await tester.tap(find.byKey(const Key('housing-room-12-3')));
    await tester.pumpAndSettle();
    expect(repo.opened, ['enc-room-12']);
    // Taken beds are shown but cannot be picked; nothing is chosen until a bed is.
    expect(find.text('занято'), findsNWidgets(2));
    expect(find.text('хотят: 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('housing-bed-1')));
    await tester.pumpAndSettle();
    expect(find.text('Выберите место'), findsOneWidget);

    await tester.tap(find.byKey(const Key('housing-bed-3')));
    await tester.pumpAndSettle();
    expect(find.text('Хочу жить здесь · место 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('housing-choose-bed')));
    await tester.pumpAndSettle();

    expect(repo.wished, ['enc-bed-3']);
    expect(find.byKey(const Key('housing-wish')), findsOneWidget);
    expect(find.text('Ваш выбор'), findsOneWidget);
    expect(find.textContaining('место назначит комендант'), findsOneWidget);
    // The wish can be changed: the rooms are still there.
    expect(find.text('Изменить выбор'), findsOneWidget);
  });

  testWidgets('a bed occupied meanwhile: said in the dialog', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        _free,
        roomsList: _oneFloor,
        wishFailure: const HousingFailure(HousingFailureKind.bedTaken),
      ),
    );
    await _openRoomAndPickBed(tester, 2);

    expect(find.textContaining('уже заселили'), findsOneWidget);
    expect(find.byKey(const Key('housing-wish')), findsNothing);
  });

  testWidgets('a wish for a bed somebody moved into asks to choose again', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        MyHousing(
          categories: const [DormitoryCategory.men],
          wish: HousingWish(
            place: decodeHousingPlace(_place()),
            chosenAtUtc: DateTime.utc(2026, 12, 14, 9),
            stillFree: false,
          ),
        ),
        roomsList: _oneFloor,
      ),
    );
    expect(find.textContaining('заселили другого студента'), findsOneWidget);
  });

  testWidgets('rooms show the fit in words and why; great fits are recommended', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepo(
        _free,
        roomsList: [
          BuildingRoomOptions(
            name: 'Корпус №1',
            address: '',
            rooms: [
              _room('12', 3, fit: _greatFit),
              _room('14', 3, fit: _emptyFit),
            ],
          ),
        ],
      ),
    );

    // Only the great fit with neighbours is recommended, not the empty room.
    expect(find.byKey(const Key('housing-recommended')), findsOneWidget);
    expect(find.text('Рекомендуем'), findsOneWidget);
    expect(
      find.byKey(const Key('housing-recommended-room-12-3')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('housing-recommended-room-14-3')),
      findsNothing,
    );
    expect(
      find.text(
        '1 человек с вашей кафедры, 1 человек с вашего факультета, курс близкий',
      ),
      findsWidgets,
    );
    expect(find.text('88%'), findsWidgets);

    // The floor (only one, so unfolded) lists both with their marks.
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
    expect(find.text('Пустая комната'), findsOneWidget);
    expect(find.text('Пока никто не живёт'), findsOneWidget);
    // An empty room's neutral 50 is not shown as a score.
    expect(find.text('50%'), findsNothing);
  });

  testWidgets('no fit from the server: no marks, no recommendation', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(_free, roomsList: _oneFloor));
    expect(find.byKey(const Key('housing-recommended')), findsNothing);
    expect(find.byKey(const Key('housing-fit-high')), findsNothing);
    expect(find.text('2/4'), findsOneWidget);
  });

  testWidgets('the room dialog shows the fit; plural forms of the reason', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepo(
        _free,
        roomsList: _oneFloor,
        details: RoomDetails(
          roomId: _details.roomId,
          buildingName: _details.buildingName,
          address: _details.address,
          floorNumber: 3,
          category: DormitoryCategory.men,
          roomNumber: '12',
          beds: _details.beds,
          fit: const RoomFit(
            score: 31,
            level: RoomFitLevel.low,
            emptyRoom: false,
            breakdown: RoomFitBreakdown(
              roommates: 5,
              sameDepartment: 0,
              sameFaculty: 0,
              courseNear: 2,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('housing-room-12-3')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('housing-fit-low')), findsOneWidget);
    expect(find.text('Слабо подходит'), findsOneWidget);
    expect(
      find.text('5 человек с других факультетов, курс близкий у 2 из 5'),
      findsOneWidget,
    );
    // A hint, not a lock: a free bed can still be chosen.
    await tester.tap(find.byKey(const Key('housing-bed-3')));
    await tester.pumpAndSettle();
    expect(find.text('Хочу жить здесь · место 3'), findsOneWidget);
  });

  testWidgets('room of the other sex: the server message and the way back', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      _FakeRepo(
        _free,
        roomsList: _oneFloor,
        wishFailure: const HousingFailure(
          HousingFailureKind.roomSexMismatch,
          message: 'В этой комнате живут студенты другого пола. Выберите другую.',
        ),
      ),
    );
    await _openRoomAndPickBed(tester, 2);

    expect(
      find.text('В этой комнате живут студенты другого пола. Выберите другую.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('housing-back-to-rooms')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('housing-choose-bed')), findsNothing);
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
    expect(repo.wished, isEmpty);
  });

  testWidgets('a resident sees the place and no chooser', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        MyHousing(
          categories: const [DormitoryCategory.men],
          residence: HousingResidence(
            place: decodeHousingPlace(_place()),
            checkedInUtc: DateTime.utc(2026, 9, 1, 8),
          ),
        ),
        roomsList: _oneFloor,
      ),
    );
    expect(find.byKey(const Key('housing-residence')), findsOneWidget);
    expect(find.text('Выберите желаемую комнату'), findsNothing);
  });

  testWidgets('no sex on the card: no chooser, an explanation', (tester) async {
    await _pump(
      tester,
      _FakeRepo(const MyHousing(categories: []), roomsList: _oneFloor),
    );
    expect(find.text('Выбор комнаты недоступен'), findsOneWidget);
    expect(find.text('Выберите желаемую комнату'), findsNothing);
  });

  testWidgets('withdraws the wish after confirming', (tester) async {
    final repo = _FakeRepo(_free, roomsList: _oneFloor);
    await repo.wish('enc-bed-2');
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('housing-withdraw')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('housing-confirm-withdraw')));
    await tester.pumpAndSettle();

    expect(repo.withdrawals, 1);
    expect(find.byKey(const Key('housing-wish')), findsNothing);
    expect(find.text('Выберите желаемую комнату'), findsOneWidget);
  });
}
