part of '../syllabus_details_screen.dart';

class _GlassTile extends StatelessWidget {
  const _GlassTile({
    required this.child,
    required this.color,
    required this.borderRadius,
    this.borderColor,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final BorderRadius borderRadius;
  final Color? borderColor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!),
      ),
      child: child,
    ),
  );
}

class _SectionCard extends StatelessWidget {
  static const _borderRadius = BorderRadius.all(Radius.circular(20));

  const _SectionCard({
    required this.number,
    required this.title,
    required this.icon,
    required this.child,
  });
  final int number;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    decoration: BoxDecoration(
      borderRadius: _borderRadius,
      boxShadow: const [
        BoxShadow(
          color: AppColors.shadowSoft,
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: _borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: _GlassTile(
          color: Colors.white.withValues(alpha: .58),
          borderRadius: _borderRadius,
          borderColor: Colors.white.withValues(alpha: .85),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            title: Text(
              '$number. $title',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .55,
                ),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    primary: false,
                    physics: const ClampingScrollPhysics(),
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
