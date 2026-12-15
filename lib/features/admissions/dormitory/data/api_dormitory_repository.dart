import 'package:dio/dio.dart';

import 'package:flutter_application_1/core/network/api_handler.dart';
import 'package:flutter_application_1/core/network/network_limits.dart';
import 'package:flutter_application_1/core/network/session_coordinator.dart';
import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';

const dormitorySummaryPath = '/api/dormitories-api/public/summary';

DormitoryCategory? _category(Object? value) => switch (value) {
  'Men' => DormitoryCategory.men,
  'Women' => DormitoryCategory.women,
  'International' => DormitoryCategory.international,
  _ => null,
};

int _count(Map value, String key) {
  final result = value[key];
  if (result is! int || result < 0) throw FormatException(key);
  return result;
}

DormitoryBuilding decodeDormitoryBuilding(Object? value) {
  if (value is! Map) throw const FormatException('Expected building');
  final name = value['name'];
  if (name is! String || name.trim().isEmpty) {
    throw const FormatException('name');
  }
  final address = value['address'];
  final rawCategories = value['categories'];
  if (rawCategories is! List) throw const FormatException('categories');
  final categories = <DormitoryPlaces>[];
  for (final raw in rawCategories) {
    if (raw is! Map) throw const FormatException('category');
    final category = _category(raw['category']);
    // A category this app does not know yet still counts in the totals.
    if (category == null) continue;
    final total = _count(raw, 'totalPlaces');
    final free = _count(raw, 'freePlaces');
    if (free > total) throw const FormatException('freePlaces');
    categories.add(
      DormitoryPlaces(category: category, totalPlaces: total, freePlaces: free),
    );
  }
  final total = _count(value, 'totalPlaces');
  final free = _count(value, 'freePlaces');
  if (free > total) throw const FormatException('freePlaces');
  return DormitoryBuilding(
    name: name.trim(),
    address: address is String ? address.trim() : '',
    totalPlaces: total,
    freePlaces: free,
    categories: categories,
  );
}

class ApiDormitoryRepository implements DormitoryRepository {
  ApiDormitoryRepository(
    this.handler, {
    this.deadline = NetworkLimits.publicOperationTimeout,
  });

  final ApiHandler handler;
  final Duration deadline;

  @override
  Future<List<DormitoryBuilding>> getBuildings() async {
    final cancel = CancelToken();
    try {
      // Anonymous route: a denial here must never refresh or end the session.
      final response = await handler
          .getData<List<DormitoryBuilding>>(
            dormitorySummaryPath,
            options: sessionOptions(SessionRequestPolicy.public),
            cancelToken: cancel,
            decode: (data) {
              if (data is! List) throw const FormatException('Expected list');
              return data.map(decodeDormitoryBuilding).toList();
            },
          )
          .timeout(
            deadline,
            onTimeout: () {
              cancel.cancel('Dormitory summary deadline exceeded');
              throw const DormitoryFailure('timeout');
            },
          );
      return response.data;
    } on ApiTransportException catch (error) {
      throw DormitoryFailure(error.details.code ?? 'network');
    } on ApiEnvelopeException {
      throw const DormitoryFailure('server');
    } on FormatException {
      throw const DormitoryFailure('malformed');
    }
  }
}
