class CampusContacts {
  const CampusContacts({
    required this.callCenter,
    required this.phones,
    required this.places,
  });

  final CampusCallCenter? callCenter;
  final List<String> phones;
  final List<CampusPlace> places;

  factory CampusContacts.fromJson(Map<String, dynamic> json) {
    final callCenter = json['callCenter'];
    final phones = json['phones'];
    final places = json['places'];
    if (phones is! List || places is! List || phones.any((p) => p is! String)) {
      throw const FormatException('Campus contacts response is invalid');
    }
    return CampusContacts(
      callCenter: callCenter == null
          ? null
          : CampusCallCenter.fromJson(
              Map<String, dynamic>.from(callCenter as Map),
            ),
      phones: phones.cast<String>().toList(),
      places: places
          .map(
            (place) =>
                CampusPlace.fromJson(Map<String, dynamic>.from(place as Map)),
          )
          .toList(),
    );
  }
}

class CampusCallCenter {
  const CampusCallCenter({required this.title, required this.phone});

  final String title;
  final String phone;

  factory CampusCallCenter.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final phone = json['phone'];
    if (title is! String || phone is! String) {
      throw const FormatException('Call center response is invalid');
    }
    return CampusCallCenter(title: title, phone: phone);
  }

  String get dial => phone.replaceAll(RegExp(r'[^\d+]'), '');
}

class CampusPlace {
  const CampusPlace({
    required this.title,
    required this.address,
    required this.description,
    required this.mapQuery,
  });

  final String title;
  final String address;
  final String? description;
  final String mapQuery;

  factory CampusPlace.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final address = json['address'];
    final mapQuery = json['mapQuery'];
    if (title is! String || address is! String || mapQuery is! String) {
      throw const FormatException('Campus place response is invalid');
    }
    return CampusPlace(
      title: title,
      address: address,
      description: json['description'] as String?,
      mapQuery: mapQuery,
    );
  }
}
