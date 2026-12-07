import 'package:flutter/material.dart';

import '../../../../shared/widgets/floating_glass_dock.dart';

import 'package:office_viewer/office_viewer.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';

class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({super.key, required this.path});
  final String path;
  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  final _controller = OfficeDocumentController();
  final _search = TextEditingController();
  bool _searching = false;
  String label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk,
        'en' => en,
        _ => ru,
      };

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
          SnackBar(
            content: Text(
              label(
                'Не удалось открыть экспорт',
                'Экспорт ашылмады',
                'Could not open sharing',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: Text(
        widget.path.split(RegExp(r'[/\\]')).last,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          tooltip: label('Поиск', 'Іздеу', 'Search'),
          icon: const Icon(Icons.search),
          onPressed: () => setState(() => _searching = !_searching),
        ),
        IconButton(
          tooltip: label('Поделиться', 'Бөлісу', 'Share'),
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
                hintText: label(
                  'Найти в документе',
                  'Құжаттан іздеу',
                  'Find in document',
                ),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_downward),
                  tooltip: label(
                    'Следующее совпадение',
                    'Келесі сәйкестік',
                    'Next match',
                  ),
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
            errorBuilder: (context, error, retry) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      label(
                        'Не удалось показать документ. Можно повторить или экспортировать файл.',
                        'Құжат көрсетілмеді. Қайталауға немесе файлды экспорттауға болады.',
                        'Could not display the document. Retry or export the file.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: retry,
                      child: Text(label('Повторить', 'Қайталау', 'Retry')),
                    ),
                    TextButton(
                      onPressed: _share,
                      child: Text(label('Поделиться', 'Бөлісу', 'Share')),
                    ),
                  ],
                ),
              ),
            ),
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
                  tooltip: label(
                    'Предыдущая страница',
                    'Алдыңғы бет',
                    'Previous page',
                  ),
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
                  tooltip: label(
                    'Следующая страница',
                    'Келесі бет',
                    'Next page',
                  ),
                  onPressed: _controller.nextPart,
                  icon: const Icon(Icons.chevron_right),
                ),
                IconButton(
                  tooltip: label('Уменьшить', 'Кішірейту', 'Zoom out'),
                  onPressed: _controller.zoomOut,
                  icon: const Icon(Icons.zoom_out),
                ),
                IconButton(
                  tooltip: label('По ширине', 'Ені бойынша', 'Fit width'),
                  onPressed: _controller.fitWidth,
                  icon: const Icon(Icons.fit_screen),
                ),
                IconButton(
                  tooltip: label('Увеличить', 'Үлкейту', 'Zoom in'),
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
