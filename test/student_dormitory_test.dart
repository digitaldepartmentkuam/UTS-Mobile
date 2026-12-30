import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/data/api_student_housing_repository.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';
import 'package:flutter_application_1/features/student/dormitory/presentation/student_dormitory_screen.dart';

import 'package:flutter_application_1/features/student/documents/application/documents_providers.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_failure.dart';
import 'package:flutter_application_1/features/student/documents/domain/documents_repository.dart';
import 'package:flutter_application_1/features/student/documents/presentation/document_screen.dart';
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

/// A standing application whose paper is as the server says.
MyHousing _withPaper(Map<String, Object?>? paper) => decodeMyHousing({
  'categories': ['Men'],
  'wish': {
    'place': _place(),
    'chosenAtUtc': '2026-12-14T09:00:00Z',
    'application': ?paper,
  },
  'history': [
    {'kind': 'Submitted', 'atUtc': '2026-12-14T09:00:00Z', 'place': _place()},
  ],
});

class _Documents implements DocumentsRepository {
  final asked = <String>[];
  @override
  Future<StudentDocument> fetchDocument(String id) async {
    asked.add(id);
    throw const DocumentsFailure(DocumentsFailureKind.notFound);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _documents = _Documents();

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

  int prepared = 0;
  @override
  Future<MyHousing> preparePaper() async {
    prepared++;
    return state = _withPaper({
      'state': 'unsigned',
      'number': '2026-0007',
      'documentId': 'doc-1',
    });
  }

  @override
  Future<MyHousing> withdraw() async {
    withdrawals++;
    return state = MyHousing(categories: state.categories);
  }
}

const _free = MyHousing(categories: [DormitoryCategory.men]);

RoomOption _room(
  String number,
  int floor, {
  RoomFit? fit,
  List<String> faculties = const [],
}) => RoomOption(
  myFaculty: faculties.isNotEmpty,
  faculties: faculties,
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

Future<_FakeRepo> _pump(
  WidgetTester tester,
  _FakeRepo repo, {
  String phone = '77011234567',
}) async {
  final container = ProviderContainer(
    overrides: [
      studentHousingRepositoryProvider.overrideWithValue(repo),
      documentsRepositoryProvider.overrideWithValue(_documents),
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

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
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
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('housing-choose-bed')),
    );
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
          {
            'bedID_Enc': 'b1',
            'bedNumber': 1,
            'free': true,
            'wishes': 3,
            'mine': true,
          },
          {
            'bedID_Enc': null,
            'bedNumber': 2,
            'free': false,
            'wishes': 0,
            'mine': false,
          },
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

    test(
      'faculties of a floor: decoded when sent, open on an older server',
      () {
        Map<String, Object?> room(Map<String, Object?> more) => {
          'roomID_Enc': 'a',
          'floorNumber': 1,
          'category': 'Men',
          'roomNumber': '101',
          'capacity': 4,
          'freePlaces': 1,
          ...more,
        };
        final rooms = decodeRoomOptions([
          {
            'name': 'Корпус №1',
            'rooms': [
              room({
                'myFaculty': true,
                'faculties': ['Факультет права'],
              }),
              room({}),
            ],
          },
        ]).single.rooms;
        expect(rooms[0].myFaculty, isTrue);
        expect(rooms[0].faculties, ['Факультет права']);
        expect(rooms[1].myFaculty, isFalse);
        expect(rooms[1].faculties, isEmpty);

        final wish = {'place': _place(), 'chosenAtUtc': '2026-12-14T09:00:00Z'};
        MyHousing my(Map<String, Object?> more) => decodeMyHousing({
          'categories': ['Men'],
          'wish': {...wish, ...more},
        });
        expect(my({'stillSuitable': false}).wish!.stillSuitable, isFalse);
        expect(my({}).wish!.stillSuitable, isTrue);
      },
    );

    test('history: decoded when sent, absent on an older server', () {
      Map<String, Object?> event(String kind) => {
        'kind': kind,
        'atUtc': '2026-12-14T09:00:00Z',
        'place': _place(),
      };
      final my = decodeMyHousing({
        'categories': ['Men'],
        'history': [
          event('CheckedIn'),
          event('SomethingNew'),
          event('Submitted'),
        ],
      });
      expect(my.history.map((e) => e.kind), [
        HousingEventKind.checkedIn,
        HousingEventKind.submitted,
      ]);
      expect(my.history.first.at, DateTime.utc(2026, 12, 14, 9));
      expect(
        decodeMyHousing({
          'categories': ['Men'],
        }).history,
        isEmpty,
      );
    });

    test('server codes', () {
      expect(
        housingFailureFor(422, 'faculty_mismatch'),
        HousingFailureKind.facultyMismatch,
      );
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

  testWidgets('floors of the own faculty come first, under their heading', (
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
              _room('12', 3),
              _room('41', 4, faculties: ['Факультет права']),
            ],
          ),
        ],
      ),
    );
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Этажи вашего факультета'), lessThan(top('Этаж 4')));
    expect(top('Этаж 4'), lessThan(top('Общие этажи')));
    expect(top('Общие этажи'), lessThan(top('Этаж 3')));
    expect(find.text('Факультет права'), findsOneWidget);
  });

  testWidgets('no kept floors: one list without headings', (tester) async {
    await _pump(tester, _FakeRepo(_free, roomsList: _twoFloors));
    expect(find.text('Этажи вашего факультета'), findsNothing);
    expect(find.text('Общие этажи'), findsNothing);
  });

  testWidgets('the floor of the wish went to another faculty', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        MyHousing(
          categories: const [DormitoryCategory.men],
          wish: HousingWish(
            place: decodeHousingPlace(_place()),
            chosenAtUtc: DateTime.utc(2026, 12, 14, 9),
            stillFree: true,
            stillSuitable: false,
          ),
        ),
        roomsList: _oneFloor,
      ),
    );
    expect(
      find.textContaining('закрепили за другим факультетом'),
      findsOneWidget,
    );
    expect(find.textContaining('место назначит комендант'), findsNothing);
  });

  testWidgets('room → bed → the wish is saved, the chooser folds', (
    tester,
  ) async {
    final repo = await _pump(tester, _FakeRepo(_free, roomsList: _oneFloor));

    expect(find.text('Подайте заявку: выберите комнату'), findsOneWidget);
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
    expect(find.text('Подать заявку · место 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('housing-choose-bed')));
    await tester.pumpAndSettle();

    expect(repo.wished, ['enc-bed-3']);
    expect(find.byKey(const Key('housing-wish')), findsOneWidget);
    expect(find.text('Ваша заявка'), findsOneWidget);
    expect(find.textContaining('место назначит комендант'), findsOneWidget);
    // The wish can be changed: the rooms are folded, not gone.
    expect(find.text('Выбрать другую комнату'), findsOneWidget);
    expect(find.byKey(const Key('housing-room-12-3')), findsNothing);
    await _tapKey(tester, 'housing-rooms-toggle');
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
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

  testWidgets('a wish for a bed somebody moved into asks to choose again', (
    tester,
  ) async {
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
    // No steps for a place that is gone, and the rooms are open at once.
    expect(find.text('Комендант'), findsNothing);
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
    // Folded by hand, they come back with the button.
    await _tapKey(tester, 'housing-rooms-toggle');
    expect(find.byKey(const Key('housing-room-12-3')), findsNothing);
    await _tapKey(tester, 'housing-choose-again');
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
  });

  testWidgets(
    'rooms show the fit in words and why; great fits are recommended',
    (tester) async {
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
    },
  );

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
    expect(find.text('Подать заявку · место 3'), findsOneWidget);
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
          message:
              'В этой комнате живут студенты другого пола. Выберите другую.',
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
    expect(find.text('Подайте заявку: выберите комнату'), findsNothing);
  });

  HousingEvent event(HousingEventKind kind, int day) => HousingEvent(
    kind: kind,
    at: DateTime.utc(2026, 12, day, 9),
    place: decodeHousingPlace(_place()),
  );
  MyHousing waiting({bool stillFree = true}) => MyHousing(
    categories: const [DormitoryCategory.men],
    wish: HousingWish(
      place: decodeHousingPlace(_place()),
      chosenAtUtc: DateTime.utc(2026, 12, 14, 9),
      stillFree: stillFree,
    ),
    history: [event(HousingEventKind.submitted, 14)],
  );

  testWidgets('a folded part unfolds smoothly', (tester) async {
    await _pump(tester, _FakeRepo(waiting()));
    final card = find.byKey(const Key('housing-status'));
    final folded = tester.getSize(card).height;
    await tester.tap(find.byKey(const Key('housing-status-toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final halfway = tester.getSize(card).height;
    await tester.pumpAndSettle();
    expect(halfway, greaterThan(folded));
    expect(halfway, lessThan(tester.getSize(card).height));
  });

  testWidgets('pulling down reloads the application; no button for it', (
    tester,
  ) async {
    final repo = await _pump(tester, _FakeRepo(waiting()));
    expect(find.byIcon(Icons.refresh), findsNothing);
    repo.state = _free;
    await tester.fling(
      find.byKey(const Key('housing-wish')),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('housing-wish')), findsNothing);
  });

  testWidgets('the history is folded and opens on a tap', (tester) async {
    await _pump(tester, _FakeRepo(waiting(), roomsList: _oneFloor));
    expect(find.textContaining('на рассмотрении у коменданта'), findsOneWidget);
    expect(find.text('Заявка подана'), findsNothing);
    await _tapKey(tester, 'housing-status-toggle');
    expect(find.text('Заявка подана'), findsOneWidget);
    expect(find.textContaining('14 декабря 2026'), findsOneWidget);
    expect(find.byKey(const Key('housing-status-all')), findsNothing);
  });

  testWidgets(
    'an unsigned application asks for the signature and opens the document',
    (tester) async {
      await _pump(
        tester,
        _FakeRepo(
          _withPaper({
            'state': 'unsigned',
            'number': '2026-0007',
            'documentId': 'doc-1',
          }),
          roomsList: _oneFloor,
        ),
      );
      expect(find.textContaining('осталась ваша подпись'), findsOneWidget);
      expect(find.byKey(const Key('housing-step-1')), findsOneWidget);
      expect(find.textContaining('на рассмотрении'), findsNothing);
      await _tapKey(tester, 'housing-status-toggle');
      expect(find.text('Заявление № 2026-0007'), findsOneWidget);
      await _tapKey(tester, 'housing-sign');
      expect(find.byType(DocumentScreen), findsOneWidget);
      expect(_documents.asked, ['doc-1']);
    },
  );

  testWidgets('the signature is a step of its own, with its time', (
    tester,
  ) async {
    final my = decodeMyHousing({
      'categories': ['Men'],
      'wish': {
        'place': _place(),
        'chosenAtUtc': '2026-12-14T09:00:00Z',
        'application': {'state': 'signed', 'documentId': 'doc-1'},
      },
      'history': [
        {'kind': 'Signed', 'atUtc': '2026-12-15T09:00:00Z', 'place': _place()},
        {
          'kind': 'Submitted',
          'atUtc': '2026-12-14T09:00:00Z',
          'place': _place(),
        },
      ],
    });
    await _pump(tester, _FakeRepo(my, roomsList: _oneFloor));
    await _tapKey(tester, 'housing-status-toggle');
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Заявление подписано'), lessThan(top('Заявка подана')));
    expect(find.textContaining('15 декабря 2026'), findsOneWidget);
    // The application itself and the submission: the signed paper names no bed.
    expect(
      find.text('Корпус №1, этаж 3, комната 12, место 2'),
      findsNWidgets(2),
    );
  });

  testWidgets('no document yet: why, and the student asks for it', (
    tester,
  ) async {
    final repo = _FakeRepo(
      _withPaper({
        'state': 'problem',
        'number': '2026-0007',
        'problem': 'В вашем профиле не заполнено: курс.',
      }),
      roomsList: _oneFloor,
    );
    await _pump(tester, repo);
    expect(find.textContaining('не удалось оформить'), findsOneWidget);
    expect(find.text('В вашем профиле не заполнено: курс.'), findsOneWidget);
    await _tapKey(tester, 'housing-prepare');
    expect(repo.prepared, 1);
    expect(find.byKey(const Key('housing-sign')), findsOneWidget);
  });

  testWidgets(
    'signed, on paper, not asked for or unknown: only the warden is waited for',
    (tester) async {
      for (final paper in [
        {'state': 'signed', 'documentId': 'doc-1'},
        {'state': 'paper'},
        {'state': 'none'},
        {'state': 'something-new'},
        null,
      ]) {
        await tester.pumpWidget(const SizedBox());
        await _pump(tester, _FakeRepo(_withPaper(paper), roomsList: _oneFloor));
        expect(
          find.textContaining('на рассмотрении у коменданта'),
          findsOneWidget,
          reason: '$paper',
        );
        expect(find.byKey(const Key('housing-sign')), findsNothing);
        expect(find.byKey(const Key('housing-prepare')), findsNothing);
      }
    },
  );

  testWidgets('approving: nothing to do, the application can be read', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepo(
        _withPaper({'state': 'approving', 'documentId': 'doc-1'}),
        roomsList: _oneFloor,
      ),
    );
    expect(find.text('Согласование'), findsOneWidget);
    expect(find.text('Комендант'), findsNothing);
    expect(find.textContaining('ничего не нужно'), findsOneWidget);
    expect(find.byKey(const Key('housing-open-paper')), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('a refused document is made anew, the bed stays chosen', (
    tester,
  ) async {
    final repo = _FakeRepo(
      _withPaper({'state': 'closed'}),
      roomsList: _oneFloor,
    );
    await _pump(tester, repo);
    expect(find.textContaining('отклонено или отозвано'), findsOneWidget);
    expect(find.text('Оформить заявление заново'), findsOneWidget);
    expect(find.byKey(const Key('housing-room-12-3')), findsNothing);
    await _tapKey(tester, 'housing-prepare');
    expect(repo.prepared, 1);
  });

  testWidgets('no overflow on a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(
      tester,
      _FakeRepo(
        _withPaper({
          'state': 'approving',
          'documentId': 'doc-1',
          'documents': {'identity': 'uploaded'},
        }),
      ),
    );
    await _tapKey(tester, 'housing-documents-toggle');
    await _tapKey(tester, 'housing-status-toggle');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refusal says why, and the student may apply again', (
    tester,
  ) async {
    final my = decodeMyHousing({
      'categories': ['Men'],
      'history': [
        {
          'kind': 'Rejected',
          'atUtc': '2026-12-15T09:00:00Z',
          'place': _place(),
          'reasonCode': 'MissingDocuments',
          'reason': 'слова сервера',
          'comment': ' Принесите справку ',
        },
        {
          'kind': 'Submitted',
          'atUtc': '2026-12-14T09:00:00Z',
          'place': _place(),
        },
      ],
    });
    await _pump(tester, _FakeRepo(my, roomsList: _oneFloor));
    expect(find.text('В заселении отказано'), findsOneWidget);
    expect(
      find.text('Не хватает документов или данных. Принесите справку'),
      findsOneWidget,
    );
    // There is no application any more: nothing to withdraw, the rooms are open.
    expect(find.byKey(const Key('housing-menu')), findsNothing);
    expect(find.byKey(const Key('housing-room-12-3')), findsOneWidget);
    expect(find.text('Подайте заявку: выберите комнату'), findsOneWidget);
  });

  testWidgets(
    '«another reason» shows the comment; an unknown code the words of the server',
    (tester) async {
      HousingEvent refused(String code, {String? comment}) => HousingEvent(
        kind: HousingEventKind.rejected,
        at: DateTime.utc(2026, 12, 15, 9),
        place: decodeHousingPlace(_place()),
        reasonCode: code,
        reason: 'Слова сервера',
        comment: comment,
      );
      await _pump(
        tester,
        _FakeRepo(
          MyHousing(
            categories: const [DormitoryCategory.men],
            history: [
              refused('RejectOther', comment: 'Мест для вас нет'),
              refused('New'),
            ],
          ),
          roomsList: _oneFloor,
        ),
      );
      expect(find.text('Мест для вас нет'), findsOneWidget);
      await _tapKey(tester, 'housing-status-toggle');
      expect(find.text('Слова сервера'), findsOneWidget);
    },
  );

  testWidgets('status line of a resident: folded, then all of it', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepo(
        MyHousing(
          categories: const [DormitoryCategory.men],
          residence: HousingResidence(
            place: decodeHousingPlace(_place()),
            checkedInUtc: DateTime.utc(2026, 12, 19, 9),
          ),
          history: [
            event(HousingEventKind.transferred, 19),
            event(HousingEventKind.checkedIn, 18),
            event(HousingEventKind.submitted, 17),
            event(HousingEventKind.withdrawn, 16),
            event(HousingEventKind.submitted, 15),
          ],
        ),
      ),
    );
    expect(find.text('Вас переселили'), findsOneWidget);
    expect(find.text('Вы заселены'), findsOneWidget);
    expect(find.text('Заявка подана'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('housing-status-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('housing-status-all')));
    await tester.pumpAndSettle();
    expect(find.text('Заявка подана'), findsNWidgets(2));
  });

  testWidgets('an older server sends no history: no status card', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(_free, roomsList: _oneFloor));
    expect(find.byKey(const Key('housing-status')), findsNothing);
  });

  testWidgets('no sex on the card: no chooser, an explanation', (tester) async {
    await _pump(
      tester,
      _FakeRepo(const MyHousing(categories: []), roomsList: _oneFloor),
    );
    expect(find.text('Выбор комнаты недоступен'), findsOneWidget);
    expect(find.text('Подайте заявку: выберите комнату'), findsNothing);
  });

  testWidgets('withdraws the wish after confirming', (tester) async {
    final repo = _FakeRepo(_free, roomsList: _oneFloor);
    await repo.wish('enc-bed-2');
    await _pump(tester, repo);

    await _tapKey(tester, 'housing-menu');
    await tester.tap(find.byKey(const Key('housing-withdraw')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('housing-confirm-withdraw')));
    await tester.pumpAndSettle();

    expect(repo.withdrawals, 1);
    expect(find.byKey(const Key('housing-wish')), findsNothing);
    expect(find.text('Подайте заявку: выберите комнату'), findsOneWidget);
  });
}
