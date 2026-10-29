import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/features/admissions/application/data/mock_application_repository.dart';
import 'package:flutter_application_1/features/admissions/application/domain/applicant_application.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_repository.dart';

final applicationRepositoryProvider = Provider<ApplicationRepository>(
  (ref) => MockApplicationRepository(),
);

final recentApplicationsProvider =
    NotifierProvider<RecentApplicationsNotifier, List<ApplicantApplication>>(
      RecentApplicationsNotifier.new,
    );

class RecentApplicationsNotifier extends Notifier<List<ApplicantApplication>> {
  @override
  List<ApplicantApplication> build() => const [];

  void grant(ApplicantApplication application) {
    final safeApplication = ApplicantApplication(
      number: application.number,
      accessCode: '',
      educationLevel: application.educationLevel,
      programName: application.programName,
      lastName: application.lastName,
      firstName: application.firstName,
      middleName: application.middleName,
      phone: application.phone,
      email: application.email,
      address: application.address,
      studyMode: application.studyMode,
      fundingType: application.fundingType,
      documents: application.documents,
      status: application.status,
      history: application.history,
    );
    state = [
      safeApplication,
      ...state.where((item) => item.number != application.number),
    ];
  }

  void clear() => state = const [];
}
