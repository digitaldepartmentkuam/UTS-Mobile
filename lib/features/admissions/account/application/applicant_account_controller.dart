import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/account/data/api_applicant_account_repository.dart';
import 'package:flutter_application_1/features/admissions/account/domain/applicant_account.dart';

final applicantAccountRepositoryProvider = Provider<ApplicantAccountRepository>(
  (ref) => ApiApplicantAccountRepository(ref.watch(apiHandlerProvider)),
);

final applicantAccountProvider =
    AsyncNotifierProvider<ApplicantAccountController, ApplicantAccount?>(
      ApplicantAccountController.new,
    );

class ApplicantAccountController extends AsyncNotifier<ApplicantAccount?> {
  @override
  Future<ApplicantAccount?> build() {
    return ref.watch(applicantAccountRepositoryProvider).read();
  }

  Future<ApplicantAccount> register(ApplicantRegistration registration) async {
    // Пока регистрация отложена, не вызываем репозиторий и сетевой POST.
    throw const ApplicantRegisterException(
      ApplicantRegistrationFailure.unavailable,
    );
  }
}
