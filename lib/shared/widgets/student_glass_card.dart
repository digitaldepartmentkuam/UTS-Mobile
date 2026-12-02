import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Shared surface for student screens: cream canvas, sapphire accents, glass cards.
class StudentGlassCard extends StatelessWidget {
  const StudentGlassCard({super.key, required this.child, this.margin = EdgeInsets.zero, this.color});
  final Widget child;
  final EdgeInsetsGeometry margin;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 20, offset: Offset(0, 6))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? Colors.white.withValues(alpha: .62),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: .86)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: ListTileTheme(
              data: const ListTileThemeData(
                iconColor: AppColors.primary,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                titleTextStyle: TextStyle(
                  color: Color(0xFF111111),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                subtitleTextStyle: TextStyle(
                  color: Color(0x9E111111),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}
