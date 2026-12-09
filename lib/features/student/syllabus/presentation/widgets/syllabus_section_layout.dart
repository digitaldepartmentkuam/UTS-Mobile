part of '../syllabus_details_screen.dart';

const _noTileBorder = Border();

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
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(bottom: 9),
    child: ExpansionTile(
      visualDensity: VisualDensity.compact,
      shape: _noTileBorder,
      collapsedShape: _noTileBorder,
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: EdgeInsets.zero,
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
      leading: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
      title: Text(
        '$number. $title',
        style: const TextStyle(
          fontSize: 14,
          height: 1.25,
          fontWeight: FontWeight.w700,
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
              child: ColoredBox(color: AppColors.background, child: child),
            ),
          ),
        ),
      ],
    ),
  );
}
