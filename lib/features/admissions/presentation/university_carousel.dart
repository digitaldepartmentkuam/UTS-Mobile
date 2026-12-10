import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/content/application/public_content_providers.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';
import 'package:flutter_application_1/features/admissions/presentation/public_content_detail_screen.dart';
import 'package:flutter_application_1/features/admissions/programs/presentation/admissions_error.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';

/// Стопка постов: свайп влево уносит карточку и открывает следующую,
/// свайп вправо возвращает предыдущую.
class UniversityCarousel extends ConsumerStatefulWidget {
  const UniversityCarousel({super.key});

  @override
  ConsumerState<UniversityCarousel> createState() => _UniversityCarouselState();
}

class _UniversityCarouselState extends ConsumerState<UniversityCarousel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fly;
  int _index = 0;
  int _itemCount = 0;
  double _width = 300;
  Offset _drag = Offset.zero;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  int _step = 0;
  bool _settling = false;

  @override
  void initState() {
    super.initState();
    _fly = AnimationController(
      duration: const Duration(milliseconds: 280),
      vsync: this,
    )..addListener(_onFly);
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  void _onFly() {
    if (_settling) return;
    final t = Curves.easeOutCubic.transform(_fly.value);
    setState(() => _drag = Offset.lerp(_from, _to, t)!);
    if (_fly.status != AnimationStatus.completed) return;
    _settling = true;
    _fly.reset();
    setState(() {
      if (_step != 0 && _itemCount > 0) {
        _index = (_index + _step).clamp(0, _itemCount - 1);
      }
      _step = 0;
      _drag = Offset.zero;
    });
    _settling = false;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_fly.isAnimating) return;
    setState(() => _drag += details.delta);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_fly.isAnimating || _itemCount == 0) return;
    final velocity = details.primaryVelocity ?? 0;
    var step = 0;
    if (velocity.abs() > 650) {
      step = velocity < 0 ? 1 : -1;
    } else if (_drag.dx.abs() > 84) {
      step = _drag.dx < 0 ? 1 : -1;
    }
    if (step > 0 && _index >= _itemCount - 1) step = 0;
    if (step < 0 && _index <= 0) step = 0;
    _step = step;
    _from = _drag;
    _to = switch (step) {
      1 => Offset(-_width * 1.25, _drag.dy * .35),
      -1 => Offset(_width * 1.25, _drag.dy * .35),
      _ => Offset.zero,
    };
    _fly.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final slides = ref.watch(admissionCarouselProvider(language));
    return slides.when(
      loading: () => const _CarouselStatus(child: CircularProgressIndicator()),
      error: (_, _) => _CarouselStatus(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(applicantServerError(context), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  ref.invalidate(admissionCarouselProvider(language)),
              child: Text(l.retry),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        _itemCount = items.length;
        final index = _index.clamp(0, items.length - 1);
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        return Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                _width = constraints.maxWidth;
                final imageHeight = _width * 9 / 16;
                final textScale = (scale - 1).clamp(0.0, 2.2);
                final contentHeight = imageHeight + 84 + textScale * 36.0;
                final screenHeight = MediaQuery.sizeOf(context).height * .4;
                final height = contentHeight > screenHeight
                    ? contentHeight
                    : screenHeight;
                return SizedBox(
                  height: height,
                  child: _Deck(
                    items: items,
                    index: index,
                    drag: _drag,
                    width: _width,
                    onDragUpdate: _onDragUpdate,
                    onDragEnd: _onDragEnd,
                    onOpen: (item) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PublicContentDetailScreen(item: item),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _Deck extends StatelessWidget {
  const _Deck({
    required this.items,
    required this.index,
    required this.drag,
    required this.width,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onOpen,
  });

  final List<PublicContentItem> items;
  final int index;
  final Offset drag;
  final double width;
  final GestureDragUpdateCallback onDragUpdate;
  final GestureDragEndCallback onDragEnd;
  final ValueChanged<PublicContentItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final current = items[index];
    final next = index + 1 < items.length ? items[index + 1] : null;
    final previous = index > 0 ? items[index - 1] : null;
    final revealNext = (-drag.dx / 160).clamp(0.0, 1.0);
    final revealPrevious = (drag.dx / width).clamp(0.0, 1.0);
    return Stack(
      alignment: Alignment.center,
      children: [
        if (next != null)
          Transform.translate(
            offset: Offset(0, 16 * (1 - revealNext)),
            child: Transform.scale(
              scale: .94 + .06 * revealNext,
              child: _CarouselCard(item: next),
            ),
          ),
        if (previous != null && drag.dx > 0)
          Transform.translate(
            offset: Offset(-width * .82 + drag.dx, 8),
            child: Transform.rotate(
              angle: -.08 * (1 - revealPrevious),
              child: _CarouselCard(item: previous),
            ),
          ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onOpen(current),
          onHorizontalDragUpdate: onDragUpdate,
          onHorizontalDragEnd: onDragEnd,
          child: Transform.translate(
            offset: drag,
            child: Transform.rotate(
              angle: (drag.dx / 700).clamp(-.32, .32),
              child: KeyedSubtree(
                key: ValueKey('carousel-front-${current.id}'),
                child: _CarouselCard(item: current),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CarouselStatus extends StatelessWidget {
  const _CarouselStatus({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DecoratedBox(
        decoration: admissionPostDecoration,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  const _CarouselCard({required this.item});

  final PublicContentItem item;

  @override
  Widget build(BuildContext context) {
    final image = item.imageUri(AppConfig.apiBaseUrl);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: SizedBox.expand(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.white, Colors.white],
            stops: [0, .14, 1],
          ).createShader(rect),
          child: DecoratedBox(
            decoration: admissionPostDecoration,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: ColoredBox(
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: image == null
                          ? const ColoredBox(color: Colors.white)
                          : _FeedMedia(url: image),
                    ),
                    ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF101828),
                            fontSize: 18,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.36,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedMedia extends StatelessWidget {
  const _FeedMedia({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFE9EDF2),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 1000,
        errorBuilder: (_, _, _) => const ColoredBox(
          color: Color(0xFFE9EDF2),
          child: Icon(Icons.photo_outlined, color: AppColors.primary),
        ),
      ),
    );
  }
}
