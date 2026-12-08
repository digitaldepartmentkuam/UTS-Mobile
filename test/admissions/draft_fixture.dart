import 'package:flutter_application_1/features/admissions/application/domain/admissions_draft.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';

ApplicantPersonalCard completePersonalCard({Map<PersonalCardField, String> changes = const {}}) =>
    ApplicantPersonalCard(
      values: {
        PersonalCardField.lastName: 'Примеров',
        PersonalCardField.firstName: 'Тест',
        PersonalCardField.middleName: 'Примерович',
        PersonalCardField.gender: 'male',
        PersonalCardField.birthDate: '2005-04-12',
        PersonalCardField.nationality: 'Тестовая',
        PersonalCardField.citizenship: 'Казахстан',
        PersonalCardField.identityNumber: 'TEST-123',
        PersonalCardField.identityIssuer: 'Тестовый орган',
        PersonalCardField.identityIssuedOn: '2023-05-20',
        PersonalCardField.iin: '000000000000',
        PersonalCardField.institution: 'Тестовая школа',
        PersonalCardField.graduationYear: '2024',
        PersonalCardField.studyLanguage: 'ru',
        PersonalCardField.registeredAddress: 'Тестовый адрес',
        PersonalCardField.phones: '+7 700 000 00 00',
        ...changes,
      },
      fatherUnknown: true, motherUnknown: true,
      socialStatuses: {ApplicantSocialStatus.none},
    );

class MemoryAdmissionsDraftRepository implements AdmissionsDraftRepository {
  MemoryAdmissionsDraftRepository({AdmissionsDraft? initial}) : draft = initial ?? AdmissionsDraft();
  AdmissionsDraft draft;
  bool readError = false, saveError = false;
  int reads = 0, writes = 0, clears = 0;
  @override
  Future<AdmissionsDraft> read() async {
    reads++;
    if (readError) throw StateError('Read failed');
    return draft;
  }
  @override
  Future<void> write(AdmissionsDraft value) async {
    writes++;
    if (saveError) throw StateError('Write failed');
    draft = value;
  }
  @override
  Future<void> clear() async { clears++; draft = AdmissionsDraft(); }
}

EducationProgram draftCatalogProgram(String id) => EducationProgram(
  id: id, admissionId: id, courseId: 'course-$id', academicYearId: 'year+/=',
  name: 'Образовательная программа $id', code: '6B-$id',
  educationLevel: 'bachelor', examType: 'ent', languageTrack: 'Russian',
);
ProgramsPage draftCatalogPage({String id = 'one', int page = 1, int total = 1}) => ProgramsPage(
  items: [draftCatalogProgram(id)],
  totalCount: total, pageNumber: page, pageSize: 1,
);
