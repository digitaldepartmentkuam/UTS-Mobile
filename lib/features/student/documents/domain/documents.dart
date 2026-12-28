/// Документы с ЭЦП (documents-api). Приложение ничего не решает само: кнопки
/// берутся из `canSign`, `canWithdraw`, `hasCard` — это права, посчитанные сервером.
library;

/// `signing`, `signed`, `rejected`, `withdrawn`, `none`. Незнакомое значение — [unknown]:
/// такой документ показывается «В работе» и без действий.
enum DocumentStatus { signing, signed, rejected, withdrawn, none, unknown }

class DocumentSignature {
  const DocumentSignature({
    required this.signerName,
    required this.role,
    required this.signedAt,
    required this.isMine,
    this.ecpOwner,
    this.ecpNameDiffers = false,
  });

  final String signerName;
  final String role;
  final DateTime? signedAt;
  final bool isMine;

  /// Владелец ЭЦП, если подпись поставлена ключом.
  final String? ecpOwner;

  /// Сервер сверил имена: владелец ЭЦП и подписант названы по-разному.
  final bool ecpNameDiffers;
}

class UtsDocument {
  const UtsDocument({
    required this.id,
    required this.code,
    required this.title,
    required this.authorName,
    required this.createdAt,
    required this.status,
    this.isAuthor = false,
    this.canSign = false,
    this.canWithdraw = false,
    this.hasCard = false,
    this.signatures = const [],
    this.closedBy,
    this.closedReason,
  });

  final String id;
  final String code;
  final String title;
  final String authorName;
  final DateTime? createdAt;
  final DocumentStatus status;
  final bool isAuthor;
  final bool canSign;
  final bool canWithdraw;

  /// Есть PDF с подписями («карточка электронного документа»).
  final bool hasCard;
  final List<DocumentSignature> signatures;
  final String? closedBy;
  final String? closedReason;
}

class DocumentPage {
  const DocumentPage({required this.items, required this.total});
  final List<UtsDocument> items;
  final int total;
}

/// Шаблон из каталога «Новое заявление».
class DocumentTemplate {
  const DocumentTemplate({
    required this.id,
    required this.name,
    this.description,
    this.signers = const [],
  });

  final String id;
  final String name;
  final String? description;
  final List<String> signers;
}

class TemplateField {
  const TemplateField({
    required this.name,
    required this.label,
    required this.type,
    required this.isInput,
    this.value,
    this.options = const [],
    this.required = false,
    this.multiline = false,
  });

  final String name;
  final String label;

  /// `text`, `choice`, `checkbox`.
  final String type;

  /// Заполняет студент; остальные поля сервер уже заполнил.
  final bool isInput;
  final String? value;
  final List<String> options;
  final bool required;
  final bool multiline;
}

class TemplateForm {
  const TemplateForm({
    required this.id,
    required this.name,
    this.fields = const [],
    this.signers = const [],
    this.problems = const [],
  });

  final String id;
  final String name;
  final List<TemplateField> fields;

  /// «Роль: ФИО» в порядке, в котором названы в шаблоне.
  final List<String> signers;

  /// Что мешает отправить. Не пусто — отправлять нельзя.
  final List<String> problems;
}

/// Привязка личной ЭЦП к учётной записи.
enum EcpBindingState { none, pending, rejected, mismatch, confirmed, unknown }

class EcpState {
  const EcpState({
    required this.enabled,
    this.binding = EcpBindingState.none,
    this.ownerName,
    this.text,
  });

  /// `false` — подписание ЭЦП на сервере выключено.
  final bool enabled;
  final EcpBindingState binding;
  final String? ownerName;

  /// Пояснение сервера (почему нельзя подписывать).
  final String? text;
}

enum SigningState {
  waiting,
  scanned,
  signed,
  cancelled,
  expired,
  failed;

  bool get isFinal => index >= signed.index;
}

/// Операция подписи в eGov mobile. Ключ и пароль остаются в eGov mobile.
class SigningSession {
  const SigningSession({
    required this.id,
    required this.state,
    this.error,
    this.expiresAt,
    this.image,
    this.mobileLink,
    this.businessLink,
  });

  final String id;
  final SigningState state;
  final String? error;
  final DateTime? expiresAt;

  /// QR (PNG в base64) — если на этом телефоне нет eGov mobile.
  final String? image;
  final String? mobileLink;
  final String? businessLink;

  /// Ответ на опрос не повторяет ссылки и QR: берём их из начала операции.
  SigningSession updatedWith(SigningSession next) => SigningSession(
    id: id,
    state: next.state,
    error: next.error,
    expiresAt: next.expiresAt ?? expiresAt,
    image: next.image ?? image,
    mobileLink: next.mobileLink ?? mobileLink,
    businessLink: next.businessLink ?? businessLink,
  );
}

enum DocumentFailureKind {
  network,
  unauthorized,

  /// Раздел не открыт для мобильного приложения (`not_for_app`).
  notForApp,
  notFound,

  /// Отказ сервера с объяснением в [DocumentFailure.message].
  refused,
  unavailable,
}

class DocumentFailure implements Exception {
  const DocumentFailure(this.kind, [this.message]);
  final DocumentFailureKind kind;

  /// Текст сервера. Кодов отказов documents-api пока не присылает, поэтому
  /// показываем текст как есть.
  final String? message;
}
