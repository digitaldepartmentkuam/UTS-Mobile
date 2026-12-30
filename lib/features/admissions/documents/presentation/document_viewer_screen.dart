import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import '../../../../shared/widgets/floating_glass_dock.dart';

import 'package:office_viewer/office_viewer.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';

class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.path,
    this.title,
    this.confirmLabel,
    this.onPdfRetry,
    this.canShare = true,
  });

  /// Off for a draft or a file that must not leave the app as final.
  final bool canShare;
  final VoidCallback? onPdfRetry;
  final String? title;
  final String? confirmLabel;
  final String path;
  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  final _controller = OfficeDocumentController();
  final _search = TextEditingController();
  bool _searching = false;
  @override
  void initState() {
    super.initState();
    _controller.load(DocumentSource.file(widget.path));
  }

  @override
  void dispose() {
    _search.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(widget.path)],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.admissionDocumentShareError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: UniversalAppBar(
      showNotifications: false,
      title: Text(
        widget.title ?? widget.path.split(RegExp(r'[/\\]')).last,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          tooltip: context.l10n.commonSearch,
          icon: const Icon(Icons.search),
          onPressed: () => setState(() => _searching = !_searching),
        ),
        if (widget.canShare)
          IconButton(
            tooltip: context.l10n.commonShare,
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
      ],
    ),
    body: Column(
      children: [
        if (_searching)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _search,
              autofocus: true,
              decoration: InputDecoration(
                hintText: context.l10n.admissionDocumentSearch,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_downward),
                  tooltip: context.l10n.admissionDocumentNextMatch,
                  onPressed: () => _controller.search.next(),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => _controller.search.start(value),
            ),
          ),
        Expanded(
          child: OfficeDocumentView(
            controller: _controller,
            errorBuilder: (context, error, retry) => AppStateView(
              compact: false,
              icon: Icons.description_outlined,
              tone: AppStateTone.error,
              title: widget.onPdfRetry == null
                  ? context.l10n.admissionDocumentDisplayError
                  : context.l10n.contractInvalidPdf,
              onAction: widget.onPdfRetry ?? retry,
              actionLabel: context.l10n.lockRetry,
              details: !widget.canShare
                  ? null
                  : TextButton(
                      onPressed: _share,
                      child: Text(context.l10n.commonShare),
                    ),
            ),
          ),
        ),
        if (widget.confirmLabel case final label?)
          ValueListenableBuilder(
            valueListenable: _controller.partsListenable,
            builder: (context, parts, _) => FilledButton(
              onPressed: parts.isEmpty
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(label),
            ),
          ),
        SafeArea(
          top: false,
          minimum: EdgeInsets.only(
            bottom: FloatingGlassDock.clearance(context),
          ),
          child: Material(
            color: AppColors.background,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: context.l10n.admissionDocumentPreviousPage,
                  onPressed: _controller.previousPart,
                  icon: const Icon(Icons.chevron_left),
                ),
                ValueListenableBuilder(
                  valueListenable: _controller.currentPartListenable,
                  builder: (context, current, _) => ValueListenableBuilder(
                    valueListenable: _controller.partsListenable,
                    builder: (context, parts, _) => Text(
                      parts.isEmpty ? '—' : '${current + 1} / ${parts.length}',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.admissionDocumentNextPage,
                  onPressed: _controller.nextPart,
                  icon: const Icon(Icons.chevron_right),
                ),
                IconButton(
                  tooltip: context.l10n.admissionDocumentZoomOut,
                  onPressed: _controller.zoomOut,
                  icon: const Icon(Icons.zoom_out),
                ),
                IconButton(
                  tooltip: context.l10n.admissionDocumentFitWidth,
                  onPressed: _controller.fitWidth,
                  icon: const Icon(Icons.fit_screen),
                ),
                IconButton(
                  tooltip: context.l10n.admissionDocumentZoomIn,
                  onPressed: _controller.zoomIn,
                  icon: const Icon(Icons.zoom_in),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
