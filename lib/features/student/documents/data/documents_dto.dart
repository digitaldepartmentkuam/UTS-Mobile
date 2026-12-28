import '../domain/documents.dart';

/// Разбор ответов documents-api. Незнакомые состояния не дают действий.

DocumentSignature decodeSignature(Map<String, dynamic> json) {
  final ecp = json['ecp'];
  return DocumentSignature(
    signerName: _text(json['signerName']),
    role: _text(json['role']),
    signedAt: _date(json['signedAtUtc']),
    isMine: json['isMine'] == true,
    ecpOwner: ecp is Map ? _nullable(ecp['ownerName']) : null,
    ecpNameDiffers: ecp is Map && ecp['ownerMatches'] == false,
  );
}

UtsDocument decodeDocument(Map<String, dynamic> json) {
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    throw const FormatException('Invalid document');
  }
  final closed = json['closed'];
  final signatures = json['signatures'];
  final status = _status(json['status']);
  // An unknown state is shown without actions.
  final active = status != DocumentStatus.unknown;
  return UtsDocument(
    id: id,
    code: _text(json['code']),
    title: _text(json['title']),
    authorName: _text(json['authorName']),
    createdAt: _date(json['createdAtUtc']),
    status: status,
    isAuthor: json['isAuthor'] == true,
    canSign: active && json['canSign'] == true,
    canWithdraw: active && json['canWithdraw'] == true,
    hasCard: json['hasCard'] == true,
    signatures: [
      if (signatures is List)
        for (final item in signatures)
          if (item is Map<String, dynamic>) decodeSignature(item),
    ],
    closedBy: closed is Map ? _nullable(closed['byName']) : null,
    closedReason: closed is Map ? _nullable(closed['reason']) : null,
  );
}

DocumentPage decodeDocumentPage(Map<String, dynamic> json) {
  final items = json['items'];
  if (items is! List) throw const FormatException('Missing items');
  return DocumentPage(
    items: [
      for (final item in items)
        if (item is Map<String, dynamic>) decodeDocument(item),
    ],
    total: json['totalCount'] is int ? json['totalCount'] as int : 0,
  );
}

DocumentTemplate decodeTemplate(Map<String, dynamic> json) {
  final signers = json['signers'];
  return DocumentTemplate(
    id: _text(json['id']),
    name: _text(json['name']),
    description: _nullable(json['description']),
    signers: [
      if (signers is List)
        for (final s in signers)
          if (s is String) s,
    ],
  );
}

TemplateField decodeTemplateField(Map<String, dynamic> json) {
  final options = json['options'];
  return TemplateField(
    name: _text(json['name']),
    label: _text(json['label']),
    type: _text(json['type']),
    isInput: json['source'] == 'input',
    value: _nullable(json['value']),
    options: [
      if (options is List)
        for (final o in options)
          if (o is String) o,
    ],
    required: json['required'] == true,
    multiline: json['multiline'] == true,
  );
}

TemplateForm decodeTemplateForm(Map<String, dynamic> json) {
  final fields = json['fields'];
  final signers = json['signers'];
  final problems = json['problems'];
  return TemplateForm(
    id: _text(json['id']),
    name: _text(json['name']),
    fields: [
      if (fields is List)
        for (final f in fields)
          if (f is Map<String, dynamic>) decodeTemplateField(f),
    ],
    signers: [
      if (signers is List)
        for (final s in signers)
          if (s is Map)
            [
              _text(s['label']),
              if (s['people'] is List)
                (s['people'] as List)
                    .whereType<Map>()
                    .map((p) => _text(p['fullName']))
                    .join(', '),
            ].where((part) => part.isNotEmpty).join(': '),
    ],
    problems: [
      if (problems is List)
        for (final p in problems)
          if (p is String) p,
    ],
  );
}

EcpState decodeEcpState(Map<String, dynamic> json) {
  final binding = json['binding'];
  return EcpState(
    enabled: json['enabled'] == true,
    binding: binding is Map ? _binding(binding['state']) : EcpBindingState.none,
    ownerName: binding is Map ? _nullable(binding['ownerName']) : null,
    text: binding is Map ? _nullable(binding['text']) : null,
  );
}

SigningSession decodeSigningSession(Map<String, dynamic> json) {
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    throw const FormatException('Invalid signing session');
  }
  return SigningSession(
    id: id,
    state: _signing(json['state']),
    error: _nullable(json['error']),
    expiresAt: _date(json['expiresAtUtc']),
    image: _nullable(json['image']),
    mobileLink: _nullable(json['mobileLink']),
    businessLink: _nullable(json['businessLink']),
  );
}

DocumentStatus _status(Object? value) =>
    DocumentStatus.values.asNameMap()[value] ?? DocumentStatus.unknown;

EcpBindingState _binding(Object? value) =>
    EcpBindingState.values.asNameMap()[value] ?? EcpBindingState.unknown;

/// Незнакомое состояние считается ожиданием: сервер сам завершит операцию.
SigningState _signing(Object? value) =>
    SigningState.values.asNameMap()[value] ?? SigningState.waiting;

String _text(Object? value) => value is String ? value : '';

String? _nullable(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
