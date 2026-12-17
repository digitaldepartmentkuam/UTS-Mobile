import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/l10n/localization_extensions.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:flutter_application_1/features/admissions/application/presentation/application_preview_builder.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_preview_data.dart';

class ApplicationPreviewScreen extends StatefulWidget {
  const ApplicationPreviewScreen({super.key, required this.data});

  final ApplicationPreviewData data;

  @override
  State<ApplicationPreviewScreen> createState() =>
      _ApplicationPreviewScreenState();
}

class _ApplicationPreviewScreenState extends State<ApplicationPreviewScreen> {
  static const double _pageWidth = 794;
  static const double _pageHeight = 1123;
  static const double _pageGap = 28;
  static const double _minZoom = 0.5;
  static const double _maxZoom = 4;

  final TransformationController _transformController =
      TransformationController();
  final GlobalKey _viewerKey = GlobalKey();
  double _zoom = 1.0;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_updateZoom);
  }

  @override
  void didUpdateWidget(covariant ApplicationPreviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _resetZoom();
    }
  }

  @override
  void dispose() {
    _transformController.removeListener(_updateZoom);
    _transformController.dispose();
    super.dispose();
  }

  void _updateZoom() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _zoom).abs() > 0.005 && mounted) {
      setState(() => _zoom = scale);
    }
  }

  void _changeZoom(double delta) {
    final target = (_zoom + delta).clamp(_minZoom, _maxZoom).toDouble();
    if ((target - _zoom).abs() < 0.001) return;

    final viewerBox =
        _viewerKey.currentContext?.findRenderObject() as RenderBox?;
    final focalPoint = viewerBox == null
        ? Offset.zero
        : viewerBox.size.center(Offset.zero);
    final scenePoint = _transformController.toScene(focalPoint);

    _transformController.value = Matrix4.identity()
      ..translateByDouble(focalPoint.dx, focalPoint.dy, 0, 1)
      ..scaleByDouble(target, target, 1, 1)
      ..translateByDouble(-scenePoint.dx, -scenePoint.dy, 0, 1);
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final document = ApplicationPreviewBuilder.buildDocument(widget.data, l10n);
    return Scaffold(
      backgroundColor: const Color(0xFFE7EBF0),
      appBar: UniversalAppBar(
        title: Text(l10n.applicationPreview),
        actions: [
          IconButton(
            key: const Key('preview-zoom-out'),
            tooltip: l10n.admissionDocumentZoomOut,
            onPressed: _zoom <= _minZoom + 0.01
                ? null
                : () => _changeZoom(-0.25),
            icon: const Icon(Icons.remove),
          ),
          IconButton(
            key: const Key('preview-zoom-in'),
            tooltip: l10n.admissionDocumentZoomIn,
            onPressed: _zoom >= _maxZoom - 0.01
                ? null
                : () => _changeZoom(0.25),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            key: const Key('preview-zoom-reset'),
            tooltip: l10n.applicationPreviewResetZoom,
            onPressed: _resetZoom,
            icon: const Icon(Icons.fit_screen),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = 16.0;
            final availableWidth = math.max(
              1.0,
              constraints.maxWidth - padding * 2,
            );
            final fitScale = math.min(1.0, availableWidth / _pageWidth);
            final pageCount = document.requiresContinuation ? 2 : 1;
            final logicalHeight =
                (_pageHeight * pageCount) + (_pageGap * (pageCount - 1));
            final contentHeight = logicalHeight * fitScale;

            return InteractiveViewer(
              key: _viewerKey,
              transformationController: _transformController,
              minScale: _minZoom,
              maxScale: _maxZoom,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(120),
              child: SizedBox(
                width: constraints.maxWidth,
                height: math.max(
                  constraints.maxHeight,
                  contentHeight + padding * 2,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(padding),
                    child: SizedBox(
                      width: _pageWidth * fitScale,
                      height: contentHeight,
                      child: FittedBox(
                        fit: BoxFit.fill,
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: _pageWidth,
                          height: logicalHeight,
                          child: Column(
                            children: [
                              _ApplicationPage(
                                key: const Key('application-a4-page-1'),
                                document: document,
                                useContinuationReferences:
                                    document.requiresContinuation,
                              ),
                              if (document.requiresContinuation) ...[
                                const SizedBox(height: _pageGap),
                                _ContinuationPage(
                                  key: const Key('application-a4-page-2'),
                                  data: widget.data,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.zoom_in, size: 18),
              const SizedBox(width: 8),
              Text(
                '${(_zoom * 100).round()}%',
                key: const Key('preview-zoom-indicator'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  l10n.applicationPreviewZoomDescription,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicationPage extends StatelessWidget {
  const _ApplicationPage({
    super.key,
    required this.document,
    required this.useContinuationReferences,
  });

  final ApplicationPreviewDocument document;
  final bool useContinuationReferences;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recipient = useContinuationReferences
        ? [
            l10n.applicationPreviewRecipientShort,
            l10n.applicationPreviewRecipientReference,
          ]
        : document.recipientLines;
    final applicant = useContinuationReferences
        ? [
            l10n.applicationPreviewApplicantShort,
            l10n.applicationPreviewApplicantReference,
          ]
        : document.applicantLines;
    final details = useContinuationReferences
        ? [l10n.applicationPreviewDetailsReference]
        : document.detailLines;

    return _Paper(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(92, 78, 72, 68),
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'Times New Roman',
            fontSize: 19,
            height: 1.42,
            color: Colors.black,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 380,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in recipient) Text(line),
                      const SizedBox(height: 18),
                      for (final line in applicant) Text(line),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 54),
              Center(
                child: Text(
                  document.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              for (final paragraph in document.bodyParagraphs) ...[
                Text(paragraph, textAlign: TextAlign.justify),
                const SizedBox(height: 20),
              ],
              for (final line in details) ...[
                Text(line),
                const SizedBox(height: 10),
              ],
              const Spacer(),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 28,
                runSpacing: 8,
                children: [
                  Text(document.formattedDate),
                  Text(document.signatureLabel),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinuationPage extends StatelessWidget {
  const _ContinuationPage({super.key, required this.data});

  final ApplicationPreviewData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <(String, String)>[
      (l10n.applicationPreviewUniversity, data.university),
      (l10n.applicationPreviewRector, data.rectorFullName),
      (l10n.applicationPreviewName, data.fullName),
      (l10n.applicationAddress, data.address),
      (l10n.profilePhone, data.phone),
      (
        l10n.studentUiEmail,
        data.email.isEmpty ? l10n.studentUiNotSpecified : data.email,
      ),
      (l10n.applicationLevel, data.educationLevel),
      (l10n.applicationPreviewProgramCode, data.programCode),
      (l10n.applicationProgram, data.programName),
      (l10n.applicationStudyMode, data.studyMode),
      (l10n.applicationFundingType, data.fundingType),
    ];
    return _Paper(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(72, 68, 72, 68),
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'Times New Roman',
            fontSize: 18,
            height: 1.4,
            color: Colors.black,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  l10n.applicationPreviewContinuation,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 21,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.applicationPreviewContinuationHelp,
                style: const TextStyle(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final row in rows) ...[
                        Text(
                          row.$1,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SelectableText(row.$2),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _ApplicationPreviewScreenState._pageWidth,
    height: _ApplicationPreviewScreenState._pageHeight,
    child: Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black38,
      child: child,
    ),
  );
}
