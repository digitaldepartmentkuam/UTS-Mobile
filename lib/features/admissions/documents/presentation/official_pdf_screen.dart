import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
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
            return const AppStateView.loading(compact: false);
          }
          final failed = snapshot.hasError;
          return AppStateView(
            compact: false,
            icon: failed ? Icons.error_outline : Icons.picture_as_pdf_outlined,
            tone: failed ? AppStateTone.error : AppStateTone.success,
            title: failed ? l10n.documentsPdfError : l10n.documentsPdfReady,
            actionIcon: failed ? Icons.refresh : Icons.open_in_new,
            actionLabel: failed ? l10n.retry : l10n.documentsViewInApp,
            onAction: failed
                ? () => setState(() => _validation = _validate())
                : () =>
                      launchUrl(widget.url, mode: LaunchMode.inAppBrowserView),
            details: OutlinedButton.icon(
              onPressed: () =>
                  launchUrl(widget.url, mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.public),
              label: Text(l10n.documentsOpenBrowser),
            ),
          );
        },
      ),
    );
  }

}
