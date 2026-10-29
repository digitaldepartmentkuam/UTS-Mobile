import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_repository.dart';

class MockApplicationRepository implements ApplicationRepository {
  final Map<String, ApplicantApplication> _applications = {};
  var _sequence = 124;

  @override
  Future<ApplicantApplication> create(ApplicantApplication draft) async {
    _sequence++;
    final number =
        'APP-${DateTime.now().year}-${_sequence.toString().padLeft(6, '0')}';
    final code = 'DEMO-${(_sequence * 7919).toRadixString(36).toUpperCase()}';
    final created = ApplicantApplication(
      number: number,
      accessCode: code,
      educationLevel: draft.educationLevel,
      programName: draft.programName,
      lastName: draft.lastName,
      firstName: draft.firstName,
      middleName: draft.middleName,
      phone: draft.phone,
      email: draft.email,
      address: draft.address,
      studyMode: draft.studyMode,
      fundingType: draft.fundingType,
      documents: draft.documents,
      status: ApplicationStatus.submitted,
      history: [
        StatusHistoryEntry(ApplicationStatus.submitted, DateTime.now()),
      ],
    );
    _applications[number] = created;
    return created;
  }

  @override
  Future<ApplicantApplication?> access(String number, String code) async {
    final item = _applications[number.trim().toUpperCase()];
    return item?.accessCode == code.trim().toUpperCase() ? item : null;
  }

  @override
  Future<ApplicantApplication> changeStatus(
    String number,
    ApplicationStatus status, {
    String? note,
    Set<String> revisionDocumentIds = const {},
  }) async {
    final current = _required(number);
    final documents = current.documents
        .map(
          (document) => document.copyWith(
            needsRevision:
                status == ApplicationStatus.revisionRequired &&
                revisionDocumentIds.contains(document.documentId),
            note: revisionDocumentIds.contains(document.documentId)
                ? note
                : document.note,
          ),
        )
        .toList();
    return _save(
      current.copyWith(
        status: status,
        documents: documents,
        history: [
          ...current.history,
          StatusHistoryEntry(status, DateTime.now(), note: note),
        ],
      ),
    );
  }

  @override
  Future<ApplicantApplication> replaceDemoAttachment(
    String number,
    String documentId,
    String fileName,
  ) async {
    final current = _required(number);
    if (current.status != ApplicationStatus.revisionRequired) {
      throw StateError('Editing is not allowed');
    }
    final target = current.documents
        .where((d) => d.documentId == documentId)
        .first;
    if (!target.needsRevision) {
      throw StateError('This document does not require revision');
    }
    return _save(
      current.copyWith(
        documents: current.documents
            .map(
              (d) => d.documentId == documentId
                  ? d.copyWith(demoFileName: fileName)
                  : d,
            )
            .toList(),
      ),
    );
  }

  @override
  Future<ApplicantApplication> resubmit(String number) async {
    final current = _required(number);
    if (current.status != ApplicationStatus.revisionRequired) {
      throw StateError('Resubmission is not allowed');
    }
    return changeStatus(
      number,
      ApplicationStatus.submitted,
      note: 'Demo resubmission',
    );
  }

  ApplicantApplication _required(String number) =>
      _applications[number] ?? (throw StateError('Application not found'));
  ApplicantApplication _save(ApplicantApplication value) {
    _applications[value.number] = value;
    return value;
  }
}
