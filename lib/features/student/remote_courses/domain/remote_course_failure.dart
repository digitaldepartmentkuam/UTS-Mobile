enum RemoteFailureKind {
  unavailable,
  unauthorized,
  forbidden,
  notFound,
  invalid,
  tooLarge,
  maintenance,
  network,
  cancelled,
  storage,
  incomplete,
  unknown,
}

class RemoteFailure implements Exception {
  const RemoteFailure(this.kind, {this.uncertain = false, this.status});
  final RemoteFailureKind kind;
  final bool uncertain;
  final int? status;
}
