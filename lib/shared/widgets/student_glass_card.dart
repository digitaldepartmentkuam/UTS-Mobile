import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Shared surface for student screens: cream canvas, sapphire accents, glass cards.
class StudentGlassCard extends StatelessWidget {
  static const _borderRadius = BorderRadius.all(Radius.circular(22));

  const StudentGlassCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry margin;
  final Color? color;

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
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? Colors.white.withValues(alpha: .62),
            borderRadius: _borderRadius,
            border: Border.all(color: Colors.white.withValues(alpha: .86)),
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
      ),
    ),
  );
}
