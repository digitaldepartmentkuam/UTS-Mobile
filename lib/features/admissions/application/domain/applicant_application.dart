import 'package:flutter_application_1/features/admissions/documents/domain/admission_document.dart';

import 'application_study_options.dart';

enum ApplicationStatus {
  draft,
  submitted,
  underReview,
  revisionRequired,
  preApproved,
  rejected,
  cancelled,
}

class ApplicationDocument {
  const ApplicationDocument({
    required this.documentId,
    this.demoFileName,
    this.needsRevision = false,
    this.note,
  });
  final String documentId;
  final String? demoFileName;
  final bool needsRevision;
  final String? note;
  ApplicationDocument copyWith({
    String? demoFileName,
    bool? needsRevision,
    String? note,
  }) => ApplicationDocument(
    documentId: documentId,
    demoFileName: demoFileName ?? this.demoFileName,
    needsRevision: needsRevision ?? this.needsRevision,
    note: note ?? this.note,
  );
}

class StatusHistoryEntry {
  const StatusHistoryEntry(this.status, this.changedAt, {this.note});
  final ApplicationStatus status;
  final DateTime changedAt;
  final String? note;
}

class ApplicantApplication {
  const ApplicantApplication({
    required this.number,
    required this.accessCode,
    required this.educationLevel,
    required this.programName,
    required this.lastName,
    required this.firstName,
    required this.phone,
    required this.documents,
    required this.status,
    required this.history,
    this.middleName,
    this.email,
    this.address = '',
    this.studyMode,
    this.fundingType,
  });
  final String number;
  final String accessCode;
  final EducationLevel educationLevel;
  final String programName;
  final String lastName;
  final String firstName;
  final String? middleName;
  final String phone;
  final String? email;
  final List<ApplicationDocument> documents;
  final ApplicationStatus status;
  final List<StatusHistoryEntry> history;
  final String address;
  final ApplicationStudyMode? studyMode;
  final ApplicationFundingType? fundingType;
  ApplicantApplication copyWith({
    ApplicationStatus? status,
    List<ApplicationDocument>? documents,
    List<StatusHistoryEntry>? history,
    String? address,
    ApplicationStudyMode? studyMode,
    ApplicationFundingType? fundingType,
  }) => ApplicantApplication(
    number: number,
    accessCode: accessCode,
    educationLevel: educationLevel,
    programName: programName,
    lastName: lastName,
    firstName: firstName,
    middleName: middleName,
    phone: phone,
    email: email,
    documents: documents ?? this.documents,
    status: status ?? this.status,
    history: history ?? this.history,
    address: address ?? this.address,
    studyMode: studyMode ?? this.studyMode,
    fundingType: fundingType ?? this.fundingType,
  );
}
