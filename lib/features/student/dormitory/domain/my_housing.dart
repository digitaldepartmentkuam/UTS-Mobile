import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';

export 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart'
    show DormitoryCategory;

/// One bed: where the student lives or the one they would like.
class HousingPlace {
  const HousingPlace({
    required this.buildingName,
    required this.address,
    required this.floorNumber,
    required this.category,
    required this.roomNumber,
    required this.bedNumber,
  });

  final String buildingName;
  final String address;
  final int floorNumber;
  final DormitoryCategory? category;
  final String roomNumber;
  final int bedNumber;
}

class HousingResidence {
  const HousingResidence({
    required this.place,
    required this.checkedInUtc,
    this.paymentDate,
  });

  final HousingPlace place;
  final DateTime checkedInUtc;
  final DateTime? paymentDate;
}

/// The bed the student would like. Only a wish: it holds nothing, the warden decides.
class HousingWish {
  const HousingWish({
    required this.place,
    required this.chosenAtUtc,
    required this.stillFree,
  });

  final HousingPlace place;
  final DateTime chosenAtUtc;

  /// False: somebody has been checked into it since; the student should choose again.
  final bool stillFree;
}

/// `GET /api/dormitories-api/my`.
class MyHousing {
  const MyHousing({required this.categories, this.residence, this.wish});

  /// Floors the card allows (sex, citizenship). Empty: sex is not on the card.
  final List<DormitoryCategory> categories;
  final HousingResidence? residence;
  final HousingWish? wish;

  bool get canChoose => residence == null && categories.isNotEmpty;
}

/// The server's word for how well a room fits; the app only colours by it.
enum RoomFitLevel { high, medium, low, empty }

/// Counts behind the score, never names: who already lives in the room.
class RoomFitBreakdown {
  const RoomFitBreakdown({
    required this.roommates,
    required this.sameDepartment,
    required this.sameFaculty,
    required this.courseNear,
  });

  final int roommates;
  final int sameDepartment;
  final int sameFaculty;
  final int courseNear;
}

/// How well a room suits this student, as the server computed it now.
/// A hint, never a lock. Absent when the server does not send it.
class RoomFit {
  const RoomFit({
    required this.score,
    required this.level,
    required this.emptyRoom,
    this.breakdown,
  });

  final int score;
  final RoomFitLevel level;
  final bool emptyRoom;
  final RoomFitBreakdown? breakdown;

  /// Worth the «Рекомендуем» mark: a great fit with real neighbours.
  bool get recommended => level == RoomFitLevel.high && !emptyRoom;
}

/// A room with at least one free place on a floor the student may choose.
class RoomOption {
  const RoomOption({
    required this.roomId,
    required this.floorNumber,
    required this.category,
    required this.roomNumber,
    required this.capacity,
    required this.freePlaces,
    this.fit,
  });

  final String roomId;
  final int floorNumber;
  final DormitoryCategory? category;
  final String roomNumber;
  final int capacity;
  final int freePlaces;
  final RoomFit? fit;
}

/// One bed of a room the student opened. [bedId] is set only for a free bed.
class BedOption {
  const BedOption({
    required this.number,
    required this.free,
    this.bedId,
    this.wishes = 0,
    this.mine = false,
  });

  final String? bedId;
  final int number;
  final bool free;

  /// Other students who would like this bed too (no names).
  final int wishes;

  /// It is this student's own wish.
  final bool mine;
}

/// `GET /my/rooms/{id}/beds`: the room in detail, with every bed.
class RoomDetails {
  const RoomDetails({
    required this.roomId,
    required this.buildingName,
    required this.address,
    required this.floorNumber,
    required this.category,
    required this.roomNumber,
    required this.beds,
    this.fit,
  });

  final String roomId;
  final String buildingName;
  final String address;
  final int floorNumber;
  final DormitoryCategory? category;
  final String roomNumber;
  final List<BedOption> beds;
  final RoomFit? fit;

  int get freePlaces => beds.where((b) => b.free).length;
}

class BuildingRoomOptions {
  const BuildingRoomOptions({
    required this.name,
    required this.address,
    required this.rooms,
  });

  final String name;
  final String address;
  final List<RoomOption> rooms;
}

enum HousingFailureKind {
  network,
  unauthorized,
  gateway,
  notStudent,
  sexUnknown,
  alreadyResiding,
  categoryMismatch,
  roomFull,
  bedTaken,
  race,
  noWish,

  /// Students of the other sex live in the room (`room_sex_mismatch`).
  roomSexMismatch,
  unavailable,
}

class HousingFailure implements Exception {
  const HousingFailure(this.kind, {this.message});
  final HousingFailureKind kind;

  /// The server's own wording, when it sent one.
  final String? message;

  /// The list of rooms is stale: reload it.
  bool get staleRooms =>
      kind == HousingFailureKind.roomFull ||
      kind == HousingFailureKind.bedTaken ||
      kind == HousingFailureKind.race ||
      kind == HousingFailureKind.roomSexMismatch;
}

abstract interface class StudentHousingRepository {
  Future<MyHousing> load();
  Future<List<BuildingRoomOptions>> rooms();
  Future<RoomDetails> roomDetails(String roomId);

  /// Records [bedId] as the bed the student would like (replaces an earlier wish).
  Future<MyHousing> wish(String bedId);

  /// Withdraws the wish.
  Future<MyHousing> withdraw();
}
