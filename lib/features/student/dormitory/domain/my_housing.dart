import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';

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

/// Where the application stands as a paper the student signs.
enum HousingPaperState {
  /// No signature is asked for on this server (or an older one).
  none,

  /// There is no document yet: the student asks for it.
  missing,
  preparing,
  problem,

  /// Waits for the student's signature.
  unsigned,

  /// Signed by the student, waits for others.
  approving,
  signed,

  /// The document was withdrawn or refused: a new one is needed.
  closed,

  /// The warden took it on paper.
  onPaper,
}

/// The application by the form: its number and the document to sign in «Документы».
class HousingPaper {
  const HousingPaper({
    this.state = HousingPaperState.none,
    this.number,
    this.documentId,
    this.problem,
    this.documents,
  });

  final HousingPaperState state;
  final String? number;
  final String? documentId;

  /// Null: this server asks for no documents (or is an older one).
  final HousingDocuments? documents;

  /// Why the document could not be made, in the server's words.
  final String? problem;

  /// The student has to ask for the document (again).
  bool get canPrepare =>
      state == HousingPaperState.missing ||
      state == HousingPaperState.problem ||
      state == HousingPaperState.closed;

  bool get canSign => state == HousingPaperState.unsigned && documentId != null;
}

/// The student's application for a place, with the bed they would like. Nobody is housed
/// without one. It does not hold the bed: the warden decides.
class HousingWish {
  const HousingWish({
    required this.place,
    required this.chosenAtUtc,
    required this.stillFree,
    this.stillSuitable = true,
    this.paper = const HousingPaper(),
  });

  final HousingPlace place;
  final DateTime chosenAtUtc;
  final HousingPaper paper;

  /// False: somebody has been checked into it since; the student should choose again.
  final bool stillFree;

  /// False: the floor has since been kept for other faculties; the student should choose again.
  final bool stillSuitable;
}

enum HousingEventKind {
  submitted,

  /// Another bed was chosen: the same application, changed.
  changed,

  /// The student signed the application.
  signed,
  withdrawn,

  /// The warden refused the application; the student may apply again.
  rejected,
  checkedIn,
  transferred,
  checkedOut,
}

/// One step in the life of the student's application or stay.
class HousingEvent {
  const HousingEvent({
    required this.kind,
    required this.at,
    required this.place,
    this.reasonCode,
    this.reason,
    this.comment,
  });

  final HousingEventKind kind;
  final DateTime at;
  final HousingPlace place;

  /// Why the application was refused (only for [HousingEventKind.rejected]).
  /// [reason] is the server's Russian wording, for a code the app does not know.
  final String? reasonCode;
  final String? reason;

  /// What the warden wrote to the student.
  final String? comment;
}

/// `GET /api/dormitories-api/my`.
class MyHousing {
  const MyHousing({
    required this.categories,
    this.residence,
    this.wish,
    this.history = const [],
  });

  /// Floors the card allows (sex, citizenship). Empty: sex is not on the card.
  final List<DormitoryCategory> categories;
  final HousingResidence? residence;
  final HousingWish? wish;

  /// Newest first. Empty: nothing has happened yet (or an older server).
  final List<HousingEvent> history;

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
    this.myFaculty = false,
    this.faculties = const [],
  });

  final String roomId;
  final int floorNumber;
  final DormitoryCategory? category;
  final String roomNumber;
  final int capacity;
  final int freePlaces;
  final RoomFit? fit;

  /// The floor is kept for the student's own faculty.
  final bool myFaculty;

  /// Whom the floor is kept for. Empty: open to every faculty (or an older server).
  final List<String> faculties;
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

  /// The floor is kept for other faculties (`faculty_mismatch`).
  facultyMismatch,
  roomFull,
  roomNotFound,
  bedTaken,
  race,
  noWish,

  /// The identity document is not in the card yet (`identity_required`).
  identityRequired,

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
      kind == HousingFailureKind.facultyMismatch ||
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

  /// Asks for the application to sign, when there is none or it was closed.
  Future<MyHousing> preparePaper();
}
