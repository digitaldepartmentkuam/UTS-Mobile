import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/dormitory/application/dormitory_providers.dart';
import 'package:flutter_application_1/features/admissions/dormitory/domain/dormitory_building.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

class DormitoryScreen extends ConsumerWidget {
  const DormitoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final t = l10n;
    final buildings = ref.watch(dormitoryBuildingsProvider);
    Future<void> refresh() async {
      ref.invalidate(dormitoryBuildingsProvider);
      try {
        await ref.read(dormitoryBuildingsProvider.future);
      } catch (_) {}
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.dormitoryTitle),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: buildings.isLoading ? null : refresh,
            icon: const Icon(Icons.refresh, color: AppColors.primary),
          ),
        ],
      ),
      body: buildings.when(
        skipLoadingOnRefresh: false,
        loading: () => const AppStateView.loading(),
        error: (_, _) => AppStateView(
          icon: Icons.cloud_off_outlined,
          title: t.housingCouldNotLoadData,
          description: t.housingCheckConnectionTryAgain,
          tone: AppStateTone.error,
          actionLabel: l10n.retry,
          onAction: refresh,
        ),
        data: (active) {
          int free(DormitoryCategory c) =>
              active.fold(0, (sum, b) => sum + b.freeIn(c));
          final hasInternational = active.any(
            (b) => b.has(DormitoryCategory.international),
          );
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                FloatingGlassDock.clearance(context),
              ),
              children: [
                StudentGlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.housingAvailablePlaces,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _FreeTile(
                                key: const Key('dormitory-free-men'),
                                icon: Icons.man_outlined,
                                label: t.housingMaleSection,
                                value: free(DormitoryCategory.men),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FreeTile(
                                key: const Key('dormitory-free-women'),
                                icon: Icons.woman_outlined,
                                label: t.housingFemaleSection,
                                value: free(DormitoryCategory.women),
                              ),
                            ),
                          ],
                        ),
                        if (hasInternational) ...[
                          const SizedBox(height: 12),
                          _FreeTile(
                            icon: Icons.public_outlined,
                            label: t.housingInternationalStudents,
                            value: free(DormitoryCategory.international),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  t.housingActiveBuildings,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (active.isEmpty)
                  AppStateView(
                    icon: Icons.apartment_outlined,
                    title: t.housingNoActiveBuildings,
                    scrollable: false,
                  )
                else
                  for (final b in active) ...[
                    _BuildingCard(building: b, t: t),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 8),
                Text(
                  t.housingPlacesAreAllocatedByAdmissions,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FreeTile extends StatelessWidget {
  const _FreeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.primaryContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryText,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BuildingCard extends StatelessWidget {
  const _BuildingCard({required this.building, required this.t});

  final DormitoryBuilding building;
  final AppLocalizations t;

  String _label(DormitoryCategory c) => switch (c) {
    DormitoryCategory.men => t.housingMalePlaces,
    DormitoryCategory.women => t.housingFemalePlaces,
    DormitoryCategory.international => t.housingInternational,
  };

  @override
  Widget build(BuildContext context) {
    final b = building;
    final hasFree = b.freePlaces > 0;
    final men = b.has(DormitoryCategory.men);
    final women = b.has(DormitoryCategory.women);
    final kind = men && !women && !b.has(DormitoryCategory.international)
        ? t.housingMaleBuilding
        : women && !men && !b.has(DormitoryCategory.international)
        ? t.housingFemaleBuilding
        : null;
    final lines = <String>[
      [?kind, if (b.address.isNotEmpty) b.address].join(' · '),
      for (final c in b.categories)
        '${_label(c.category)}: ${c.freePlaces} '
            '${t.housingOf} ${c.totalPlaces}',
    ].where((line) => line.isNotEmpty).toList();
    return StudentGlassCard(
      child: ListTile(
        leading: Icon(
          kind == null
              ? Icons.apartment_outlined
              : men
              ? Icons.man_outlined
              : Icons.woman_outlined,
        ),
        title: Text(b.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(lines.join('\n')),
        isThreeLine: lines.length > 1,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${b.freePlaces}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: hasFree ? AppColors.success : AppColors.error,
              ),
            ),
            Text(
              hasFree ? t.housingFree : t.housingFull,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
