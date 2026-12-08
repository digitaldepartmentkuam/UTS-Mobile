import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/campus_contacts.dart';

class ApiCampusContactsRepository {
  ApiCampusContactsRepository(this._handler);

  final ApiHandler _handler;

  Future<CampusContacts> getContacts() async {
    final envelope = await _handler.getData<CampusContacts>(
      '/api/admissions/public/contacts',
      decode: (data) {
        if (data is! Map) {
          throw const FormatException('Expected campus contacts object');
        }
        return CampusContacts.fromJson(Map<String, dynamic>.from(data));
      },
    );
    return envelope.data;
  }
}
