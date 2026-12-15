import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/my_housing.dart';

const _base = '/api/dormitories-api/my';

DormitoryCategory? decodeHousingCategory(Object? value) => switch (value) {
  'Men' => DormitoryCategory.men,
  'Women' => DormitoryCategory.women,
  'International' => DormitoryCategory.international,
  _ => null,
};

String _text(Map value, String key) {
  final result = value[key];
  if (result is! String) throw FormatException(key);
  return result;
}

int _int(Map value, String key) {
  final result = value[key];
  if (result is! int) throw FormatException(key);
  return result;
}

DateTime _instant(Map value, String key) {
  final result = DateTime.tryParse(_text(value, key));
  if (result == null) throw FormatException(key);
  return result.toUtc();
}

HousingPlace decodeHousingPlace(Object? value) {
  if (value is! Map) throw const FormatException('place');
  return HousingPlace(
    buildingName: _text(value, 'buildingName'),
    address: value['address'] is String ? value['address'] as String : '',
    floorNumber: _int(value, 'floorNumber'),
    category: decodeHousingCategory(value['category']),
    roomNumber: _text(value, 'roomNumber'),
    bedNumber: _int(value, 'bedNumber'),
  );
}

MyHousing decodeMyHousing(Object? value) {
  if (value is! Map) throw const FormatException('Expected object');
  final categories = value['categories'];
  if (categories is! List) throw const FormatException('categories');
  final residence = value['residence'];
  final wish = value['wish'];
  DateTime? payment;
  if (residence is Map && residence['paymentDate'] is String) {
    payment = DateTime.tryParse(residence['paymentDate'] as String);
  }
  return MyHousing(
    categories: categories
        .map(decodeHousingCategory)
        .whereType<DormitoryCategory>()
        .toList(),
    residence: residence is Map
        ? HousingResidence(
            place: decodeHousingPlace(residence['place']),
            checkedInUtc: _instant(residence, 'checkedInUtc'),
            paymentDate: payment,
          )
        : null,
    wish: wish is Map
        ? HousingWish(
            place: decodeHousingPlace(wish['place']),
            chosenAtUtc: _instant(wish, 'chosenAtUtc'),
            stillFree: wish['stillFree'] != false,
          )
        : null,
  );
}

RoomFitLevel? _fitLevel(Object? value) => switch (value) {
  'high' => RoomFitLevel.high,
  'medium' => RoomFitLevel.medium,
  'low' => RoomFitLevel.low,
  'empty' => RoomFitLevel.empty,
  _ => null,
};

/// The compatibility fields of a room, or null when the server did not send
/// them (an older server) or sent something unknown: then nothing is shown.
RoomFit? decodeRoomFit(Map value) {
  final score = value['score'];
  final level = _fitLevel(value['level']);
  if (score is! int || level == null) return null;
  final b = value['breakdown'];
  RoomFitBreakdown? breakdown;
  if (b is Map &&
      b['roommates'] is int &&
      b['sameDepartment'] is int &&
      b['sameFaculty'] is int &&
      b['courseNear'] is int) {
    breakdown = RoomFitBreakdown(
      roommates: b['roommates'] as int,
      sameDepartment: b['sameDepartment'] as int,
      sameFaculty: b['sameFaculty'] as int,
      courseNear: b['courseNear'] as int,
    );
  }
  return RoomFit(
    score: score.clamp(0, 100),
    level: level,
    emptyRoom: value['emptyRoom'] == true || level == RoomFitLevel.empty,
    breakdown: breakdown,
  );
}

List<BuildingRoomOptions> decodeRoomOptions(Object? value) {
  if (value is! List) throw const FormatException('Expected list');
  return [
    for (final building in value)
      if (building is Map)
        BuildingRoomOptions(
          name: _text(building, 'name'),
          address: building['address'] is String
              ? building['address'] as String
              : '',
          rooms: [
            for (final room in (building['rooms'] as List? ?? const []))
              if (room is Map)
                RoomOption(
                  roomId: _text(room, 'roomID_Enc'),
                  floorNumber: _int(room, 'floorNumber'),
                  category: decodeHousingCategory(room['category']),
                  roomNumber: _text(room, 'roomNumber'),
                  capacity: _int(room, 'capacity'),
                  freePlaces: _int(room, 'freePlaces'),
                  fit: decodeRoomFit(room),
                ),
          ],
        )
      else
        throw const FormatException('building'),
  ];
}

RoomDetails decodeRoomDetails(Object? value) {
  if (value is! Map) throw const FormatException('Expected room');
  final beds = value['beds'];
  if (beds is! List) throw const FormatException('beds');
  return RoomDetails(
    roomId: _text(value, 'roomID_Enc'),
    buildingName: _text(value, 'buildingName'),
    address: value['address'] is String ? value['address'] as String : '',
    floorNumber: _int(value, 'floorNumber'),
    category: decodeHousingCategory(value['category']),
    roomNumber: _text(value, 'roomNumber'),
    beds: [
      for (final bed in beds)
        if (bed is Map)
          BedOption(
            number: _int(bed, 'bedNumber'),
            free: bed['free'] == true && bed['bedID_Enc'] is String,
            bedId: bed['bedID_Enc'] is String ? bed['bedID_Enc'] as String : null,
            wishes: bed['wishes'] is int ? bed['wishes'] as int : 0,
            mine: bed['mine'] == true,
          )
        else
          throw const FormatException('bed'),
    ],
    fit: decodeRoomFit(value),
  );
}

class ApiStudentHousingRepository implements StudentHousingRepository {
  const ApiStudentHousingRepository(this._handler);

  final ApiHandler _handler;

  @override
  Future<MyHousing> load() => _read(
    () => _handler.getData(
      _base,
      decode: decodeMyHousing,
      options: protectedSessionOptions,
    ),
  );

  @override
  Future<List<BuildingRoomOptions>> rooms() => _read(
    () => _handler.getData(
      '$_base/rooms',
      decode: decodeRoomOptions,
      options: protectedSessionOptions,
    ),
  );

  @override
  Future<RoomDetails> roomDetails(String roomId) => _read(
    () => _handler.getData(
      // Encrypted ids are base64: «/» and «+» must not split or change the path.
      '$_base/rooms/${Uri.encodeComponent(roomId)}/beds',
      decode: decodeRoomDetails,
      options: protectedSessionOptions,
    ),
  );

  @override
  Future<MyHousing> wish(String bedId) => _read(
    () => _handler.postData(
      '$_base/wish',
      decode: decodeMyHousing,
      data: {
        'requestData': {'bedID_Enc': bedId},
      },
      options: protectedSessionOptions,
    ),
  );

  @override
  Future<MyHousing> withdraw() => _read(
    () => _handler.deleteData(
      '$_base/wish',
      decode: decodeMyHousing,
      options: protectedSessionOptions,
    ),
  );

  Future<T> _read<T>(Future<ApiEnvelope<T>> Function() request) async {
    try {
      return (await request()).data;
    } on ApiTransportException catch (error) {
      throw HousingFailure(switch (error.kind) {
        ApiTransportFailureKind.connection ||
        ApiTransportFailureKind.timeout => HousingFailureKind.network,
        _ => housingFailureFor(error.statusCode, error.details.code),
      }, message: error.message);
    } on ApiEnvelopeException catch (error) {
      throw HousingFailure(
        housingFailureFor(error.statusCode, error.details.code),
        message: error.message,
      );
    } on FormatException {
      throw const HousingFailure(HousingFailureKind.unavailable);
    }
  }
}

HousingFailureKind housingFailureFor(int? status, String? code) =>
    switch ((status, code)) {
      (401, _) => HousingFailureKind.unauthorized,
      (403, 'not_for_app') => HousingFailureKind.gateway,
      (403, 'not_a_student') => HousingFailureKind.notStudent,
      (_, 'sex_unknown') => HousingFailureKind.sexUnknown,
      (_, 'already_residing') => HousingFailureKind.alreadyResiding,
      (_, 'category_mismatch') => HousingFailureKind.categoryMismatch,
      (_, 'room_full') => HousingFailureKind.roomFull,
      (_, 'bed_taken' || 'bed_not_found') => HousingFailureKind.bedTaken,
      (_, 'room_not_found') => HousingFailureKind.roomFull,
      (_, 'race') => HousingFailureKind.race,
      (_, 'no_wish') => HousingFailureKind.noWish,
      (_, 'room_sex_mismatch') => HousingFailureKind.roomSexMismatch,
      _ => HousingFailureKind.unavailable,
    };
