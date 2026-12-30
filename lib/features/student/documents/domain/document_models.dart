/// Вид документа. Незнакомый вид показывается как заявление.
enum DocumentKind {
  certificate,
  application;

  static DocumentKind fromWire(Object? value) =>
      value == 'certificate' ? certificate : application;
}

/// Числа на плитке «Документы».
class DocumentsSummary {
  const DocumentsSummary({required this.waiting, required this.newServices});

  final int waiting;
  final int newServices;
}

/// Апелляция или пересдача: подаётся через оценки, а не через шаблон.
class ServiceExam {
  const ServiceExam({
    required this.kind,
    required this.termIdEnc,
    required this.subjectIdEnc,
    required this.subjectName,
  });

  /// `appeal` или `retake`; передаётся серверу как пришло.
  final String kind;
  final String termIdEnc;
  final String subjectIdEnc;
  final String subjectName;

  bool get isAppeal => kind == 'appeal';
}

enum ServiceBlockReason {
  notOpenYet,
  signingUnavailable,
  unknown;

  static ServiceBlockReason fromWire(Object? value) => switch (value) {
    'not_open_yet' => notOpenYet,
    'signing_unavailable' => signingUnavailable,
    _ => unknown,
  };
}

/// Услуга, которую можно заказать. Доступность решает сервер.
class DocumentService {
  const DocumentService({
    required this.key,
    required this.kind,
    required this.title,
    required this.templateId,
    required this.isNew,
    required this.available,
    required this.callerSigns,
    this.description,
    this.reason = ServiceBlockReason.unknown,
    this.opensOn,
    this.until,
    this.signers = const [],
    this.exam,
  });

  /// Имя услуги для `seen`. Не разбирать.
  final String key;
  final DocumentKind kind;
  final String title;
  final String? description;
  final String templateId;
  final bool isNew;
  final bool available;

  /// Почему недоступна; имеет смысл при `available == false`.
  final ServiceBlockReason reason;

  /// День кампуса `yyyy-MM-dd`.
  final String? opensOn;
  final DateTime? until;
  final bool callerSigns;
  final List<String> signers;
  final ServiceExam? exam;
}

class ServiceList {
  const ServiceList({required this.items, required this.partial});

  final List<DocumentService> items;

  /// Журнал оценок не ответил: апелляций и пересдач может не хватать.
  final bool partial;
}

enum ServiceGroup { fresh, certificates, applications, unavailable }

/// Раскладывает услуги по разделам, порядок сервера сохраняется.
/// Каждая услуга попадает ровно в один раздел, пустых разделов нет.
Map<ServiceGroup, List<DocumentService>> groupServices(
  Iterable<DocumentService> services,
) {
  final groups = {
    for (final group in ServiceGroup.values) group: <DocumentService>[],
  };
  for (final service in services) {
    final group = !service.available
        ? ServiceGroup.unavailable
        : service.isNew
        ? ServiceGroup.fresh
        : service.kind == DocumentKind.certificate
        ? ServiceGroup.certificates
        : ServiceGroup.applications;
    groups[group]!.add(service);
  }
  groups.removeWhere((_, items) => items.isEmpty);
  return groups;
}

enum FormFieldType {
  text,
  choice,
  checkbox;

  /// Незнакомый тип вводится строкой.
  static FormFieldType fromWire(Object? value) => switch (value) {
    'choice' => choice,
    'checkbox' => checkbox,
    _ => text,
  };
}

class DocumentFormField {
  const DocumentFormField({
    required this.name,
    required this.label,
    required this.type,
    required this.multiline,
    required this.options,
    required this.required,
    required this.isInput,
    this.value,
  });

  final String name;
  final String label;
  final FormFieldType type;
  final bool multiline;
  final List<String> options;
  final bool required;

  /// Заполняет студент. Остальное подставил сервер.
  final bool isInput;
  final String? value;
}

class FormSigner {
  const FormSigner({required this.label, this.people = const []});

  final String label;

  /// ФИО. Пусто — подписант не найден.
  final List<String> people;
}

/// Форма услуги или заявления по экзамену.
class DocumentForm {
  const DocumentForm({
    required this.name,
    required this.fields,
    required this.signers,
    this.description,
    this.problems = const [],
    this.validDays,
  });

  final String name;
  final String? description;
  final List<DocumentFormField> fields;
  final List<FormSigner> signers;

  /// Почему сейчас нельзя отправить: текст сервера, по-русски.
  final List<String> problems;
  final int? validDays;
}

/// Ответ на апелляцию или пересдачу.
class ExamRequest {
  const ExamRequest({this.documentId, this.deadline});

  final String? documentId;
  final DateTime? deadline;
}

enum DocumentStatus {
  signing,
  signed,
  rejected,
  withdrawn,

  /// `none`: подписи не нужны.
  noSignatures,

  /// Незнакомый статус: «В работе», без действий.
  unknown;

  static DocumentStatus fromWire(Object? value) => switch (value) {
    'signing' => signing,
    'signed' => signed,
    'rejected' => rejected,
    'withdrawn' => withdrawn,
    'none' => noSignatures,
    _ => unknown,
  };
}

class DocumentSignature {
  const DocumentSignature({
    required this.signerName,
    required this.role,
    required this.stepOrder,
    required this.isMine,
    required this.canSignNow,
    this.signedAt,
    this.ecpOwner,
    this.ecpNameDiffers = false,
  });

  /// На кого выпущена ЭЦП, которой подписали.
  final String? ecpOwner;

  /// Сервер сверил имена: ЭЦП выпущена не на подписанта.
  final bool ecpNameDiffers;

  final String signerName;
  final String role;
  final int stepOrder;
  final bool isMine;
  final bool canSignNow;
  final DateTime? signedAt;
}

class DocumentClosed {
  const DocumentClosed({required this.byName, this.at, this.reason});

  final String byName;
  final DateTime? at;
  final String? reason;
}

class StudentDocument {
  const StudentDocument({
    required this.id,
    required this.code,
    required this.title,
    required this.kind,
    required this.status,
    required this.fileName,
    required this.isAuthor,
    required bool canSign,
    required bool canWithdraw,
    required this.hasCard,
    required this.signatures,
    this.authorName = '',
    this.createdAt,
    this.validUntil,
    this.templateId,
    this.closed,
  }) : canSign = canSign && status != DocumentStatus.unknown,
       canWithdraw = canWithdraw && status != DocumentStatus.unknown;

  final String id;
  final String code;
  final String title;
  final DocumentKind kind;
  final DocumentStatus status;
  final String fileName;
  final String authorName;
  final bool isAuthor;
  final bool canSign;
  final bool canWithdraw;

  /// Готов PDF с подписями.
  final bool hasCard;
  final List<DocumentSignature> signatures;
  final DateTime? createdAt;

  /// Последний день действия справки, `yyyy-MM-dd`.
  final String? validUntil;
  final String? templateId;
  final DocumentClosed? closed;

  /// Отказаться можно только от чужого документа, пока очередь студента.
  bool get canReject => canSign && !isAuthor;

  bool get isClosed =>
      status == DocumentStatus.rejected || status == DocumentStatus.withdrawn;

  bool get canResubmit => isClosed && isAuthor && templateId != null;
}

/// Четыре раздела «Моих документов»: каждый документ ровно в одном.
enum DocumentSection { waiting, active, done, closed }

class DocumentPage {
  const DocumentPage({
    required this.items,
    required this.totalCount,
    required this.pageSize,
  });

  final List<StudentDocument> items;
  final int totalCount;
  final int pageSize;
}

enum EcpBindingState {
  none,
  pending,
  rejected,
  mismatch,
  confirmed,
  unknown;

  static EcpBindingState fromWire(Object? value) =>
      EcpBindingState.values.asNameMap()[value] ?? unknown;

  bool get canBind => this == none || this == rejected || this == mismatch;
}

class EcpState {
  const EcpState({
    required this.enabled,
    this.binding = EcpBindingState.unknown,
    this.ownerName,
    this.boundAt,
    this.text,
  });

  /// Подписание включено на сервере.
  final bool enabled;
  final EcpBindingState binding;
  final String? ownerName;
  final DateTime? boundAt;

  /// Пояснение сервера, по-русски.
  final String? text;

  bool get canSign => enabled && binding == EcpBindingState.confirmed;
}

enum SigningStatus {
  waiting,
  scanned,
  signed,
  cancelled,
  expired,
  failed,

  /// Незнакомое состояние: операция считается живой, спрашиваем дальше.
  unknown;

  static SigningStatus fromWire(Object? value) =>
      SigningStatus.values.asNameMap()[value] ?? unknown;

  bool get isFinished => switch (this) {
    signed || cancelled || expired || failed => true,
    waiting || scanned || unknown => false,
  };
}

/// Операция подписи или привязки ЭЦП через eGov mobile.
class SigningOperation {
  const SigningOperation({
    required this.id,
    required this.status,
    this.expiresAt,
    this.error,
    this.image,
    this.mobileLink,
    this.businessLink,
  });

  final String id;
  final SigningStatus status;
  final DateTime? expiresAt;

  /// Почему `failed`: текст сервера, по-русски.
  final String? error;

  /// QR в base64 и ссылки приходят только в первом ответе.
  final String? image;
  final String? mobileLink;
  final String? businessLink;

  /// Новое состояние со ссылками из первого ответа.
  SigningOperation updated(SigningOperation next) => SigningOperation(
    id: id,
    status: next.status,
    expiresAt: next.expiresAt ?? expiresAt,
    error: next.error,
    image: next.image ?? image,
    mobileLink: next.mobileLink ?? mobileLink,
    businessLink: next.businessLink ?? businessLink,
  );
}

/// Начатая операция: переживает закрытие приложения.
class SigningSession {
  const SigningSession({
    required this.operation,
    this.documentId,
    this.title = '',
  });

  /// `null` — привязка ЭЦП, а не подпись документа.
  final String? documentId;
  final String title;
  final SigningOperation operation;

  SigningSession withOperation(SigningOperation next) => SigningSession(
    documentId: documentId,
    title: title,
    operation: operation.updated(next),
  );
}
