import 'package:flutter_application_1/features/student/documents/data/documents_dto.dart';
import 'package:flutter_application_1/features/student/documents/domain/document_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'documents_fixture.dart';

void main() {
  test('services land in one group each, in the server order', () {
    final list = parseServices({
      'items': [
        examServiceJson(),
        serviceJson(key: 'a', kind: 'application'),
        serviceJson(key: 'b'),
        serviceJson(key: 'c', kind: 'contract'),
        serviceJson(key: 'd', available: false, isNew: true, reason: 'other'),
      ],
      'partial': true,
    });
    expect(list.partial, isTrue);
    final groups = groupServices(list.items);
    expect(
      {
        for (final entry in groups.entries)
          entry.key: [for (final item in entry.value) item.key],
      },
      {
        ServiceGroup.fresh: ['exam:retake:Базы данных'],
        ServiceGroup.certificates: ['b'],
        // Незнакомый kind — заявление.
        ServiceGroup.applications: ['a', 'c'],
        ServiceGroup.unavailable: ['d'],
      },
    );
    expect(list.items.last.reason, ServiceBlockReason.unknown);
    expect(groupServices(const []), isEmpty);
  });

  test('a service that cannot be opened is skipped, the rest stay', () {
    final broken = examServiceJson();
    (broken['exam']! as Map)['termID_Enc'] = null;
    final list = parseServices({
      'items': [broken, 5, serviceJson(templateId: ''), serviceJson()],
      'partial': false,
    });
    expect(list.items.single.key, 'template:one');
  });

  test('unknown status keeps the document and removes its actions', () {
    final document = parseDocument(
      documentJson(status: 'archived', canSign: true, canWithdraw: true),
    );
    expect(document.status, DocumentStatus.unknown);
    expect(document.canSign, isFalse);
    expect(document.canWithdraw, isFalse);
    expect(document.canReject, isFalse);
  });

  test('nullable fields may be null or missing', () {
    final document = parseDocument({
      ...documentJson(),
      'signatures': null,
      'templateId': null,
      'closed': null,
    });
    expect(document.signatures, isEmpty);
    expect(document.canResubmit, isFalse);
    expect(parseDocument({'id': 'only-id'}).status, DocumentStatus.unknown);

    final closed = parseDocument(
      documentJson(
        status: 'rejected',
        closed: {
          'as': 'x',
          'byName': 'Декан',
          'atUtc': '2026-12-28T06:00:00Z',
          'reason': null,
        },
      ),
    );
    expect(closed.closed!.reason, isNull);
    expect(closed.canResubmit, isTrue);
  });

  test('only someone else\'s document can be refused', () {
    expect(parseDocument(documentJson(canSign: true)).canReject, isFalse);
    expect(
      parseDocument(documentJson(canSign: true, isAuthor: false)).canReject,
      isTrue,
    );
  });

  test('form tells input from profile data and survives a new type', () {
    final form = parseForm(
      formJson(
        fields: [
          fieldJson(name: 'Куда', type: 'signature-pad'),
          fieldJson(name: 'ФИО', source: 'profile', value: 'Оспанов'),
          fieldJson(name: 'Язык', type: 'choice', options: ['ru', 'kk']),
        ],
      ),
    );
    expect(form.fields.map((f) => f.type), [
      FormFieldType.text,
      FormFieldType.text,
      FormFieldType.choice,
    ]);
    expect(form.fields.map((f) => f.isInput), [true, false, true]);
    expect(form.description, isNull);
    expect(form.signers.single.people, ['Сидорова Светлана']);
  });

  test('ECP states', () {
    expect(parseEcpState(ecpJson()).canSign, isTrue);
    expect(parseEcpState(ecpJson(enabled: false)).canSign, isFalse);
    final unknown = parseEcpState(ecpJson(state: 'frozen'));
    expect(unknown.binding, EcpBindingState.unknown);
    expect(unknown.canSign, isFalse);
    expect(unknown.binding.canBind, isFalse);
    for (final state in ['none', 'rejected', 'mismatch']) {
      expect(parseEcpState(ecpJson(state: state)).binding.canBind, isTrue);
    }
    expect(parseEcpState(ecpJson(state: 'pending')).binding.canBind, isFalse);
  });

  test('an unknown operation state is still alive', () {
    final operation = parseSigning({
      'id': 'x',
      'state': 'processing',
      'expiresAtUtc': '2026-12-28T10:00:00Z',
    });
    expect(operation.status, SigningStatus.unknown);
    expect(operation.status.isFinished, isFalse);
    expect(() => parseSigning({'state': 'waiting'}), throwsFormatException);
  });

  test('links come only with the first answer and are kept', () {
    final session = SigningSession(
      documentId: 'doc',
      operation: operation(SigningStatus.waiting, mobileLink: 'egov://1'),
    ).withOperation(operation(SigningStatus.scanned));
    expect(session.operation.status, SigningStatus.scanned);
    expect(session.operation.mobileLink, 'egov://1');
  });
}
