import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

/// Shared surface for student screens: cream canvas, sapphire accents, glass cards.
class StudentGlassCard extends StatelessWidget {
  static const _borderRadius = BorderRadius.all(Radius.circular(22));

  const StudentGlassCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    decoration: BoxDecoration(
      borderRadius: _borderRadius,
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadowSoft,
          blurRadius: 20,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: _borderRadius,
      child: Stack(
        children: [
          // Blur cannot accept the route fade opacity on Impeller, so the
          // card content is a sibling. Otherwise the whole card stays blank.
          Positioned.fill(
            child: BackdropFilter(
              // The Android overscroll stretch paints a list into its own
              // transparent layer. The blur then loses the page behind it and
              // the card changes colour, so cards in a list go without it.
              enabled: Scrollable.maybeOf(context) == null,
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: const SizedBox.expand(),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: color ?? AppColors.glassSurface,
              borderRadius: _borderRadius,
              border: Border.all(color: borderColor ?? AppColors.glassBorder),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTileTheme(
                data: const ListTileThemeData(
                  iconColor: AppColors.primary,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  titleTextStyle: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  subtitleTextStyle: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
