/// Floor category as the dormitories service names it.
enum DormitoryCategory { men, women, international }

class DormitoryPlaces {
  const DormitoryPlaces({
    required this.category,
    required this.totalPlaces,
    required this.freePlaces,
  });

  final DormitoryCategory category;
  final int totalPlaces;
  final int freePlaces;
}

/// An active building from `GET /api/dormitories-api/public/summary`.
class DormitoryBuilding {
  const DormitoryBuilding({
    required this.name,
    required this.address,
    required this.totalPlaces,
    required this.freePlaces,
    required this.categories,
  });

  final String name;
  final String address;
  final int totalPlaces;
  final int freePlaces;
  final List<DormitoryPlaces> categories;

  int freeIn(DormitoryCategory category) => categories
      .where((c) => c.category == category)
      .fold(0, (sum, c) => sum + c.freePlaces);

  bool has(DormitoryCategory category) =>
      categories.any((c) => c.category == category);
}

class DormitoryFailure implements Exception {
  const DormitoryFailure(this.code);
  final String code;
}

abstract interface class DormitoryRepository {
  Future<List<DormitoryBuilding>> getBuildings();
}
