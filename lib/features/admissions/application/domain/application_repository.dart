import 'applicant_application.dart';

abstract interface class ApplicationRepository {
  Future<ApplicantApplication> create(ApplicantApplication draft);
  Future<ApplicantApplication?> access(String number, String code);
  Future<ApplicantApplication> changeStatus(
    String number,
    ApplicationStatus status, {
    String? note,
    Set<String> revisionDocumentIds,
  });
  Future<ApplicantApplication> replaceDemoAttachment(
    String number,
    String documentId,
    String fileName,
  );
  Future<ApplicantApplication> resubmit(String number);
}
