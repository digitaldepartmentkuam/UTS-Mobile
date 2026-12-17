import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/features/admissions/dormitory/data/api_dormitory_repository.dart';
import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';

final dormitoryRepositoryProvider = Provider<DormitoryRepository>(
  (ref) => ApiDormitoryRepository(ref.watch(apiHandlerProvider)),
);

final dormitoryBuildingsProvider = FutureProvider<List<DormitoryBuilding>>(
  (ref) => ref.watch(dormitoryRepositoryProvider).getBuildings(),
  retry: (_, _) => null,
);
