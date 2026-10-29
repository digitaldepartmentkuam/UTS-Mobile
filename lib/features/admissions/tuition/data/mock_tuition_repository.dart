import 'package:flutter_application_1/features/admissions/tuition/domain/tuition_fee.dart';

class MockTuitionRepository {
  Future<List<TuitionFee>> getTuitionFees() async {
    return const [
      TuitionFee(
        programCode: 'DEMO-001',
        programName: 'Информационные системы',
        academicYear: '2026–2027',
        amount: 650000,
      ),
      TuitionFee(
        programCode: 'DEMO-002',
        programName: 'Экономика',
        academicYear: '2026–2027',
        amount: 720000,
      ),
      TuitionFee(
        programCode: 'DEMO-003',
        programName: 'Педагогика',
        academicYear: '2025–2026',
        amount: 580000,
      ),
    ];
  }
}
