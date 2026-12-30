import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:office_viewer/office_viewer.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../application/remote_courses_providers.dart';
import '../../domain/remote_course.dart';
import '../../domain/remote_course_failure.dart';
import '../../domain/remote_courses_repository.dart';
import '../remote_course_formatters.dart';
import 'remote_course_layout.dart';

class RemoteAttachmentTile extends ConsumerStatefulWidget {
  const RemoteAttachmentTile(this.file, {super.key, this.submission = false});

  final RemoteFile file;
  final bool submission;

  @override
  ConsumerState<RemoteAttachmentTile> createState() =>
      _RemoteAttachmentTileState();
}

class _RemoteAttachmentTileState extends ConsumerState<RemoteAttachmentTile> {
  RemoteCancellation? _cancel;
  double? _progress;
  String? _path;
  RemoteCoursesRepository? _downloadedFrom;
  Object? _error;

  @override
  void didUpdateWidget(covariant RemoteAttachmentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submission != widget.submission ||
        oldWidget.file.id != widget.file.id ||
        oldWidget.file.bytes != widget.file.bytes) {
      _cancel?.cancel();
      _cancel = null;
      _progress = null;
      _path = null;
      _downloadedFrom = null;
      _error = null;
    }
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  Future<void> _download() async {
    if (_cancel != null) return;
    final repository = ref.read(remoteCoursesRepositoryProvider);
    final cancel = RemoteCancellation();
    setState(() {
      _cancel = cancel;
      _error = null;
      _path = null;
      _downloadedFrom = null;
      _progress = null;
    });
    try {
      final path = await repository.download(
        widget.file,
        submission: widget.submission,
        cancel: cancel,
        onProgress: (received, total) {
          if (mounted &&
              total > 0 &&
              identical(_cancel, cancel) &&
              repository.isCurrent &&
              !cancel.isCancelled) {
            setState(
              () => _progress = (received / total).clamp(0, 1).toDouble(),
            );
          }
        },
      );
      if (mounted &&
          identical(_cancel, cancel) &&
          repository.isCurrent &&
          !cancel.isCancelled) {
        setState(() {
          _path = path;
          _downloadedFrom = repository;
        });
      }
    } on RemoteFailure catch (error) {
      if (mounted &&
          identical(_cancel, cancel) &&
          repository.isCurrent &&
          !cancel.isCancelled) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted && identical(_cancel, cancel)) setState(() => _cancel = null);
    }
  }

  Future<void> _open() async {
    final path = _path;
    final repository = _downloadedFrom;
    if (path == null || repository == null || !repository.isCurrent) return;
    final file = widget.file;
    try {
      final format = await _previewFormat(File(path), file);
      if (!mounted || _path != path || !repository.isCurrent) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _AttachmentPreview(
            path: path,
            name: file.name,
            format: format,
            repository: repository,
          ),
        ),
      );
    } on FileSystemException {
      if (mounted && _path == path && repository.isCurrent) {
        setState(() {
          _path = null;
          _downloadedFrom = null;
          _error = const RemoteFailure(RemoteFailureKind.notFound);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final format = remoteExtension(widget.file.name).toUpperCase();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.insert_drive_file_outlined,
              color: remoteAccent(context),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Text(
                  widget.file.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  [
                    if (format.isNotEmpty) format,
                    remoteFileSize(context, widget.file.bytes),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_error != null)
                  Text(
                    remoteFailureText(context, _error),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                if (_cancel != null)
                  remoteProgressBar(
                    value: _progress,
                    color: remoteAccent(context),
                  ),
                if (widget.file.id == null)
                  Text(l.remoteFileUnavailable)
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _cancel != null
                          ? () => _cancel?.cancel()
                          : (_path == null ? _download : _open),
                      icon: Icon(
                        _cancel != null
                            ? Icons.close
                            : (_path == null
                                  ? Icons.download_outlined
                                  : Icons.open_in_new_outlined),
                      ),
                      label: Text(
                        _cancel != null
                            ? l.studentUiCancel
                            : (_path == null ? l.remoteDownload : l.remoteOpen),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _PreviewFormat { office, image, video, external }

Future<_PreviewFormat> _previewFormat(File file, RemoteFile metadata) async {
  final handle = await file.open();
  try {
    final header = await handle.read(16);
    bool starts(List<int> signature, [int offset = 0]) {
      if (header.length < offset + signature.length) return false;
      for (var i = 0; i < signature.length; i++) {
        if (header[offset + i] != signature[i]) return false;
      }
      return true;
    }

    final extension = remoteExtension(metadata.name);
    if (extension == 'pdf' && starts('%PDF-'.codeUnits)) {
      return _PreviewFormat.office;
    }
    if ((extension == 'docx' || extension == 'xlsx') &&
        metadata.bytes <= 30 * 1024 * 1024 &&
        starts([0x50, 0x4b, 0x03, 0x04])) {
      return _PreviewFormat.office;
    }
    if ((extension == 'png' &&
            starts([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) ||
        (const {'jpg', 'jpeg'}.contains(extension) &&
            starts([0xff, 0xd8, 0xff])) ||
        (extension == 'gif' && starts('GIF8'.codeUnits)) ||
        (extension == 'webp' &&
            starts('RIFF'.codeUnits) &&
            starts('WEBP'.codeUnits, 8))) {
      return _PreviewFormat.image;
    }
    if (extension == 'mp4' && starts('ftyp'.codeUnits, 4)) {
      return _PreviewFormat.video;
    }
    return _PreviewFormat.external;
  } finally {
    await handle.close();
  }
}

class _AttachmentPreview extends ConsumerStatefulWidget {
  const _AttachmentPreview({
    required this.path,
    required this.name,
    required this.format,
    required this.repository,
  });
  final String path, name;
  final _PreviewFormat format;
  final RemoteCoursesRepository repository;

  @override
  ConsumerState<_AttachmentPreview> createState() => _AttachmentPreviewState();
}

class _AttachmentPreviewState extends ConsumerState<_AttachmentPreview> {
  OfficeDocumentController? _office;
  VideoPlayerController? _video;
  Future<void>? _initialization;

  @override
  void initState() {
    super.initState();
    switch (widget.format) {
      case _PreviewFormat.office:
        _office = OfficeDocumentController()
          ..load(DocumentSource.file(widget.path));
      case _PreviewFormat.video:
        _video = VideoPlayerController.file(File(widget.path));
        _initialization = _video!.initialize();
      case _PreviewFormat.image || _PreviewFormat.external:
        break;
    }
  }

  @override
  void dispose() {
    _office?.dispose();
    unawaited(_video?.dispose());
    super.dispose();
  }

  Future<void> _share() async {
    if (!widget.repository.isCurrent) return;
    final box = context.findRenderObject();
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(widget.path)],
          fileNameOverrides: [
            widget.name.replaceAll(RegExp(r'[/\\\x00-\x1f]'), '_'),
          ],
          sharePositionOrigin: box is RenderBox && box.hasSize
              ? box.localToGlobal(Offset.zero) & box.size
              : null,
        ),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.remoteFileUnavailable)),
        );
      }
    }
  }

  Widget _fallback(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: OutlinedButton.icon(
        onPressed: _share,
        icon: const Icon(Icons.ios_share_outlined),
        label: Text(context.l10n.remoteOpenOutside),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(remoteCoursesRepositoryProvider);
    if (!widget.repository.isCurrent) return const SizedBox.shrink();
    final child = switch (widget.format) {
      _PreviewFormat.office => OfficeDocumentView(
        controller: _office!,
        errorBuilder: (context, error, retry) => _fallback(context),
      ),
      _PreviewFormat.image => InteractiveViewer(
        child: Center(
          child: Image.file(
            File(widget.path),
            cacheWidth: 2048,
            errorBuilder: (context, error, stack) => _fallback(context),
          ),
        ),
      ),
      _PreviewFormat.video => FutureBuilder(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _fallback(context);
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final controller = _video!;
          return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: controller,
            builder: (context, value, _) => Column(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: value.aspectRatio,
                      child: VideoPlayer(controller),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: value.isPlaying
                      ? context.l10n.remotePause
                      : context.l10n.remotePlay,
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: value.isPlaying
                      ? controller.pause
                      : controller.play,
                ),
              ],
            ),
          );
        },
      ),
      _PreviewFormat.external => _fallback(context),
    };
    return RemoteCoursePage(
      title: widget.name,
      child: Padding(padding: remotePagePadding(context), child: child),
    );
  }
}
