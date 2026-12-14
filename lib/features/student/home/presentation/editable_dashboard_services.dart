import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/student_glass_card.dart';

class DashboardModule {
  const DashboardModule(this.title, this.icon, this.open);
  final String title;
  final IconData icon;
  final VoidCallback open;
}

class EditableDashboardServices extends StatefulWidget {
  const EditableDashboardServices({super.key, required this.modules});
  final List<DashboardModule> modules;
  @override
  State<EditableDashboardServices> createState() =>
      _EditableDashboardServicesState();
}

class _EditableDashboardServicesState extends State<EditableDashboardServices>
    with SingleTickerProviderStateMixin {
  static const _storageKey = 'dashboard-service-slots-v1';
  List<int> _slots = [0, 1, 2, 3, 4];
  bool _editing = false;
  bool _ready = false;
  Future<void> _writes = Future.value();
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  String _label(String ru, String kk, String en) =>
      switch (Localizations.localeOf(context).languageCode) {
        'kk' => kk,
        'en' => en,
        _ => ru,
      };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(
        _storageKey,
      );
      if (!mounted) return;
      if (saved != null && saved.length == 5) {
        _slots = saved
            .map((s) => int.tryParse(s) ?? -1)
            .map((id) => id >= 0 && id < widget.modules.length ? id : -1)
            .toList();
      }
    } catch (_) {
      // The default slots remain usable if local storage is unavailable.
    }
    if (mounted) setState(() => _ready = true);
  }

  void _change(int slot, int module) {
    setState(() => _slots[slot] = module);
    final snapshot = _slots.map((id) => '$id').toList();
    _writes = _writes.then((_) async {
      try {
        final stored = await (await SharedPreferences.getInstance())
            .setStringList(_storageKey, snapshot);
        if (!stored) throw StateError('Storage rejected update');
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _label(
                  'Не удалось сохранить ярлыки',
                  'Таңбашалар сақталмады',
                  'Could not save shortcuts',
                ),
              ),
            ),
          );
        }
      }
    });
  }

  void _edit(bool value) {
    setState(() => _editing = value);
    if (value && !MediaQuery.disableAnimationsOf(context)) {
      _animation.repeat(reverse: true);
    } else {
      _animation.stop();
      _animation.value = 0;
    }
  }

  Future<void> _pick(int slot) async {
    final available = [
      for (var i = 0; i < widget.modules.length; i++)
        if (!_slots.contains(i)) i,
    ];
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _label(
                          'Добавить на главную',
                          'Басты бетке қосу',
                          'Add to home',
                        ),
                        style: Theme.of(dialogContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: _label('Закрыть', 'Жабу', 'Close'),
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _label(
                    'Выберите модуль для быстрого доступа',
                    'Жылдам қол жеткізу үшін модульді таңдаңыз',
                    'Choose a module for quick access',
                  ),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                if (available.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      _label(
                        'Все модули уже добавлены',
                        'Барлық модульдер қосылған',
                        'All modules are already added',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: available.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final id = available[index];
                        final module = widget.modules[id];
                        return StudentGlassCard(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.10,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                module.icon,
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              module.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: Icon(
                              Icons.add_rounded,
                              color: AppColors.primary,
                            ),
                            onTap: () => Navigator.pop(dialogContext, id),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && selected != null && !_slots.contains(selected)) {
      _change(slot, selected);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 36) / 4;
      Widget slot(int index, bool wide) {
        final id = _slots[index];
        final module = id < 0 ? null : widget.modules[id];
        final title = module?.title ?? _label('Добавить', 'Қосу', 'Add');
        return SizedBox(
          key: Key(
            const [
              'dashboard-schedule-service',
              'dashboard-attendance-service',
              'dashboard-syllabus-service',
              'dashboard-curriculum-service',
              'dashboard-academic-calendar-service',
            ][index],
          ),
          width: wide ? constraints.maxWidth : width,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) => Transform.rotate(
              angle: _editing
                  ? math.sin(_animation.value * math.pi * 2 + index * .9) * .007
                  : 0,
              child: child,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  children: [
                    GestureDetector(
                      onLongPress: _ready ? () => _edit(true) : null,
                      child: StudentGlassCard(
                        child: InkWell(
                          onTap: !_ready
                              ? null
                              : module == null
                              ? () => _pick(index)
                              : _editing
                              ? () => _pick(index)
                              : module.open,
                          child: SizedBox(
                            height: wide ? 66 : width,
                            child: wide
                                ? Row(
                                    children: [
                                      const SizedBox(width: 18),
                                      Icon(
                                        module?.icon ?? Icons.add,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 18),
                                    ],
                                  )
                                : Center(
                                    child: Icon(
                                      module?.icon ?? Icons.add,
                                      size: 30,
                                      color: AppColors.primary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    if (!wide)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                if (_editing && module != null)
                  Positioned(
                    top: -10,
                    right: -8,
                    child: IconButton.filled(
                      tooltip: _label(
                        'Удалить ярлык',
                        'Таңбашаны жою',
                        'Remove shortcut',
                      ),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                      ),
                      onPressed: () => _change(index, -1),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                  ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_editing)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _edit(false),
                child: Text(_label('Готово', 'Дайын', 'Done')),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                slot(i, false),
              ],
            ],
          ),
          const SizedBox(height: 20),
          slot(4, true),
        ],
      );
    },
  );
}
