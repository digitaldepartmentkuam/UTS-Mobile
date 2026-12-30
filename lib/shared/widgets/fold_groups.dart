// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../l10n/localized_formatters.dart';
import 'student_glass_card.dart';

/// Одна сворачиваемая группа [FoldGroups].
class FoldGroup {
  const FoldGroup({
    required this.id,
    required this.title,
    required this.icon,
    required this.children,
    this.color = AppColors.textSecondary,
    this.count,
    this.value,
    this.collapsedBadge,
    this.dividerIndent = 14,
    this.maxHeight,
  });

  final Object id;
  final String title;
  final IconData icon;
  final List<Widget> children;

  /// Цвет значка. Серый, пока группе нечего выделять.
  final Color color;

  /// Сколько строк внутри: видно и у свёрнутой группы.
  final int? count;

  /// Главное о группе, например оценка. Число строк рядом с ней путало бы.
  final Widget? value;

  /// Что нельзя прятать вместе со строками, например число ждущих документов.
  final Widget? collapsedBadge;
  final double dividerIndent;

  /// Длинный список прокручивается внутри группы, соседние остаются на виду.
  final double? maxHeight;
}

/// Группы карточками. Открыта одна: сначала первая, дальше — выбранная.
class FoldGroups extends StatefulWidget {
  const FoldGroups({super.key, required this.groups, this.expandAll = false});

  final List<FoldGroup> groups;

  /// При поиске и отборе найденное видно во всех группах сразу.
  final bool expandAll;

  @override
  State<FoldGroups> createState() => _FoldGroupsState();
}

class _FoldGroupsState extends State<FoldGroups> {
  Object? _open;
  bool _allClosed = false;

  void _toggle(FoldGroup group, bool expanded) => setState(() {
    _allClosed = expanded;
    _open = expanded ? null : group.id;
  });

  @override
  Widget build(BuildContext context) {
    final groups = widget.groups;
    // Выбранная группа могла опустеть, например после подписи документа.
    final open = _allClosed
        ? null
        : groups.any((group) => group.id == _open)
        ? _open
        : groups.firstOrNull?.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups)
          _GroupCard(
            key: ValueKey('fold-group-${group.id}'),
            group: group,
            expanded: widget.expandAll || group.id == open,
            onToggle: widget.expandAll
                ? null
                : () => _toggle(group, group.id == open),
          ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    super.key,
    required this.group,
    required this.expanded,
    required this.onToggle,
  });

  final FoldGroup group;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final duration = still ? Duration.zero : const Duration(milliseconds: 220);
    final rows = !expanded
        ? const SizedBox(width: double.infinity)
        : group.maxHeight == null
        ? _rows()
        : _ScrollingRows(maxHeight: group.maxHeight!, child: _rows());
    final count = group.count;
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: onToggle != null,
            expanded: onToggle == null ? null : expanded,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: group.color.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(group.icon, size: 18, color: group.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        group.title,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    if (!expanded) ?group.collapsedBadge,
                    if (group.value case final value?)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: value,
                      ),
                    if (count != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: Text(
                          localizedNumber(context, count),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (onToggle != null) ...[
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: expanded ? .5 : 0,
                        duration: duration,
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Не AnimatedSize нулевой длины: он заканчивается прямо во время
          // раскладки, а это ошибка.
          if (still)
            rows
          else
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: rows,
            ),
        ],
      ),
    );
  }

  Widget _rows() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, child) in group.children.indexed) ...[
        Divider(
          height: 1,
          indent: index == 0 ? 14 : group.dividerIndent,
          endIndent: 14,
          color: AppColors.divider,
        ),
        child,
      ],
    ],
  );
}

class _ScrollingRows extends StatefulWidget {
  const _ScrollingRows({required this.maxHeight, required this.child});

  final double maxHeight;
  final Widget child;

  @override
  State<_ScrollingRows> createState() => _ScrollingRowsState();
}

class _ScrollingRowsState extends State<_ScrollingRows> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: widget.maxHeight),
    // Полоса видна сразу: иначе не понять, что внутри есть ещё строки.
    child: Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        physics: const ClampingScrollPhysics(),
        child: widget.child,
      ),
    ),
  );
}
