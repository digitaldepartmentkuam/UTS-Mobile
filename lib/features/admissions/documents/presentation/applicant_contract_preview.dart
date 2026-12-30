import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';

import 'package:office_viewer/office_viewer.dart';

import '../data/applicant_contract.dart';
import 'document_viewer_screen.dart';

class ApplicantContractPreview extends ConsumerStatefulWidget {
  const ApplicantContractPreview({super.key, required this.onReady});
  final VoidCallback onReady;
  @override
  ConsumerState<ApplicantContractPreview> createState() => _PreviewState();
}

class _PreviewState extends ConsumerState<ApplicantContractPreview> {
  final _controller = OfficeDocumentController();
  late ApplicantContract _info;
  final _cancel = CancelToken();
  late Future<File> _future;
  double? _progress;
  @override
  void initState() {
    super.initState();
    _future = _load(false);
  }

  Future<File> _load(bool force) async {
    final info = await ref.refresh(applicantContractProvider.future);
    if (info == null) throw ContractNotPublished();
    if (!mounted) throw StateError('Closed');
    _info = info;
    final file = await ref.read(contractRepositoryProvider).file(
      info,
      _cancel,
      (received, total) {
        if (mounted) {
          setState(
            () => _progress = (received / (total > 0 ? total : info.sizeBytes))
                .clamp(0.0, 1.0),
          );
        }
      },
      force: force,
    );
    if (!mounted) throw StateError('Closed');
    await _controller.load(DocumentSource.file(file.path));
    if (_controller.partsListenable.value.isEmpty) throw InvalidContractPdf();
    if (mounted) widget.onReady();
    return file;
  }

  void _retry() => setState(() {
    _progress = null;
    _future = _load(true);
    // FutureBuilder subscribes on the next frame; cached metadata can fail sooner.
    _future.ignore();
  });
  @override
  void dispose() {
    _cancel.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final height = (MediaQuery.sizeOf(context).height * .48).clamp(
      160.0,
      480.0,
    );
    return FutureBuilder<File>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          final locale = Localizations.localeOf(context).toString();
          final date = DateFormat.yMd(locale)
              .add_jm()
              .format(_info.uploadedAt.toLocal());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _info.fileName,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                '$date · ${l.contractBytes(NumberFormat.decimalPattern(locale).format(_info.sizeBytes))}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: height,
                  child: OfficeDocumentView(controller: _controller),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DocumentViewerScreen(
                        path: snapshot.requireData.path,
                        title: l.admissionPaidContract,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.open_in_full),
                  label: Text(l.remoteOpen),
                ),
              ),
            ],
          );
        }
        return SizedBox(
          height: height,
          child: snapshot.connectionState == ConnectionState.done
              ? AppStateView(
                  icon: Icons.picture_as_pdf_outlined,
                  title: snapshot.error is ContractNotPublished
                      ? l.contractUnpublished
                      : snapshot.error is InvalidContractPdf
                      ? l.contractInvalidPdf
                      : l.admissionContractUnavailable,
                  actionLabel: l.lockRetry,
                  onAction: _retry,
                )
              : Center(child: CircularProgressIndicator(value: _progress)),
        );
      },
    );
  }
}
