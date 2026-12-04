import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flutter_application_1/core/providers/api_providers.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

class OfficialPdfScreen extends ConsumerStatefulWidget {
  const OfficialPdfScreen({required this.url, super.key});
  final Uri url;
  @override
  ConsumerState<OfficialPdfScreen> createState() => _OfficialPdfScreenState();
}

class _OfficialPdfScreenState extends ConsumerState<OfficialPdfScreen> {
  static const _maxBytes = 15 * 1024 * 1024;
  late Future<void> _validation;

  @override
  void initState() {
    super.initState();
    _validation = _validate();
  }

  Future<void> _validate() async {
    final response = await ref
        .read(apiHandlerProvider)
        .request<List<int>>(
          widget.url.toString(),
          method: 'GET',
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 20),
          ),
          onReceiveProgress: (received, total) {
            if (received > _maxBytes || total > _maxBytes) {
              throw const FormatException('PDF is too large');
            }
          },
        );
    final bytes = Uint8List.fromList(response.data ?? const []);
    if (bytes.length > _maxBytes ||
        bytes.length < 5 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw const FormatException('Invalid PDF');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.documentsOriginalTitle)),
      body: FutureBuilder<void>(
        future: _validation,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _message(
              l10n.documentsPdfError,
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => setState(() => _validation = _validate()),
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      widget.url,
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.public),
                    label: Text(l10n.documentsOpenBrowser),
                  ),
                ],
              ),
            );
          }
          return _message(
            l10n.documentsPdfReady,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () =>
                      launchUrl(widget.url, mode: LaunchMode.inAppBrowserView),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.documentsViewInApp),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    widget.url,
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.public),
                  label: Text(l10n.documentsOpenBrowser),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _message(String text, Widget action) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(Icons.picture_as_pdf_outlined, size: 64),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          action,
        ],
      ),
    ),
  );
}
