import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

Map<String, dynamic> jsonEnvelope(Object? data) => {
  'success': true,
  'status': 200,
  'message': 'OK',
  'data': data,
};

ResponseBody jsonResponse(
  int status,
  Object? body, {
  Map<String, List<String>> headers = const {},
}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    ...headers,
  },
);

class JsonReply {
  const JsonReply(this.status, this.body, {this.headers = const {}});
  final int status;
  final Object? body;
  final Map<String, List<String>> headers;
}

class JsonQueueAdapter implements HttpClientAdapter {
  JsonQueueAdapter(this.responses);
  final List<JsonReply> responses;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = responses.removeAt(0);
    return jsonResponse(
      response.status,
      response.body,
      headers: response.headers,
    );
  }

  @override
  void close({bool force = false}) {}
}

class OfflineJsonQueueAdapter extends JsonQueueAdapter {
  OfflineJsonQueueAdapter(super.responses);
  bool offline = true;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!offline) return super.fetch(options, requestStream, cancelFuture);
    requests.add(options);
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'synthetic offline',
    );
  }
}
