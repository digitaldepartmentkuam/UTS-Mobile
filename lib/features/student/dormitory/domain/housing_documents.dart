import 'dart:typed_data';

/// Where a document stands. [uploaded]: it is in the card and waits for a check.
enum HousingDocumentState { missing, uploaded, checked }

/// The documents the dormitory waits for (`wish.application.documents`), in two steps:
/// [identity] and, when there is one, a benefit go with the application;
/// [medical] and [receipt] are needed before check-in.
class HousingDocuments {
  const HousingDocuments({
    required this.identity,
    required this.medical,
    required this.receipt,
    this.benefit,
  });

  final HousingDocumentState identity;

  /// Null: the student has not stated a benefit, and nobody asks for one.
  final HousingDocumentState? benefit;
  final HousingDocumentState medical;
  final HousingDocumentState receipt;

  bool get readyToApply => identity != HousingDocumentState.missing;
}

/// Where a file goes: [cardSlot] is the server's name of the slot in the student's card.
enum HousingFileSlot {
  identity('IdentityDocument'),
  benefit('Benefit'),
  medical075('Medical075'),
  medical063('Medical063'),
  fluorography('Fluorography'),

  /// Not in the card: it is kept with the application, the latest file only.
  receipt(null);

  const HousingFileSlot(this.cardSlot);
  final String? cardSlot;
}

class HousingFile {
  const HousingFile({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

/// A benefit from the university's list.
class HousingBenefit {
  const HousingBenefit({
    required this.code,
    required this.nameRu,
    this.nameKk,
    this.nameEn,
  });

  final String code;
  final String nameRu;
  final String? nameKk;
  final String? nameEn;
}

enum HousingUploadFailureKind {
  network,
  unauthorized,
  tooLarge,
  wrongType,
  tooMany,

  /// The office has already checked this part of the card.
  locked,
  tooOften,
  unavailable,
}

class HousingUploadFailure implements Exception {
  const HousingUploadFailure(this.kind);
  final HousingUploadFailureKind kind;
}

/// The files live in the student's own card, once for the whole university; the receipt
/// for the stay goes to the dormitory.
abstract interface class HousingDocumentsRepository {
  /// The benefits a student can state.
  Future<List<HousingBenefit>> benefits();

  /// Adds [file]; [benefitCode] says whose paper it is for [HousingFileSlot.benefit].
  Future<void> upload(
    HousingFileSlot slot,
    HousingFile file, {
    String? benefitCode,
  });
}

enum HousingFileSource { camera, gallery, file }

abstract interface class HousingFilePicker {
  /// Null: the student changed their mind.
  Future<HousingFile?> pick(HousingFileSource source);
}
