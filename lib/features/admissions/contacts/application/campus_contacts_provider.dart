import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/api_campus_contacts_repository.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/campus_contacts.dart';

final campusContactsProvider = FutureProvider.autoDispose<CampusContacts>((
  ref,
) {
  return ApiCampusContactsRepository(ref.watch(apiHandlerProvider))
      .getContacts();
});
