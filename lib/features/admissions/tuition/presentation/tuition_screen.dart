import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/tuition/domain/tuition_fee.dart';
import 'package:flutter_application_1/features/admissions/tuition/data/mock_tuition_repository.dart';

enum TuitionSource { mock, api }

final tuitionSourceProvider =
    NotifierProvider<TuitionSourceNotifier, TuitionSource>(
      TuitionSourceNotifier.new,
    );

class TuitionSourceNotifier extends Notifier<TuitionSource> {
  @override
  TuitionSource build() => TuitionSource.mock;

  void change(TuitionSource source) {
    state = source;
  }
}

final mockTuitionProvider = FutureProvider<List<TuitionFee>>((ref) {
  return MockTuitionRepository().getTuitionFees();
});

class TuitionScreen extends ConsumerStatefulWidget {
  const TuitionScreen({super.key});

  @override
  ConsumerState<TuitionScreen> createState() => _TuitionScreenState();
}

class _TuitionScreenState extends ConsumerState<TuitionScreen> {
  String _search = '';
  String _year = '2026–2027';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final source = ref.watch(tuitionSourceProvider);

    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.tuitionTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.tuitionDataSource,
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                const SizedBox(height: 12),

                SegmentedButton<TuitionSource>(
                  segments: const [
                    ButtonSegment(
                      value: TuitionSource.mock,
                      label: Text('Mock'),
                      icon: Icon(Icons.science_outlined),
                    ),
                    ButtonSegment(
                      value: TuitionSource.api,
                      label: Text('API'),
                      icon: Icon(Icons.cloud_outlined),
                    ),
                  ],
                  selected: {source},
                  onSelectionChanged: (selection) {
                    ref
                        .read(tuitionSourceProvider.notifier)
                        .change(selection.first);
                  },
                ),

                const SizedBox(height: 24),

                if (source == TuitionSource.api)
                  _message(Icons.cloud_off_outlined, l10n.tuitionApiUnavailable)
                else
                  _buildMockContent(l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMockContent(AppLocalizations l10n) {
    final feesAsync = ref.watch(mockTuitionProvider);

    return feesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          _message(Icons.error_outline, l10n.tuitionUnavailable),
      data: (fees) {
        final filtered = fees.where((fee) {
          final matchesYear = fee.academicYear == _year;
          final matchesSearch = fee.programName.toLowerCase().contains(
            _search.toLowerCase(),
          );

          return matchesYear && matchesSearch;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: AppColors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.tuitionDemoWarning),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              decoration: InputDecoration(
                labelText: l10n.tuitionSearch,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _search = value.trim();
                });
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _year,
              decoration: InputDecoration(
                labelText: l10n.tuitionYear,
                border: const OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: '2026–2027', child: Text('2026–2027')),
                DropdownMenuItem(value: '2025–2026', child: Text('2025–2026')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _year = value);
              },
            ),

            const SizedBox(height: 20),

            if (filtered.isEmpty)
              _message(Icons.search_off, l10n.tuitionNoResults),

            for (final fee in filtered)
              SizedBox(
                width: double.infinity,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fee.programName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(fee.programCode),
                        const SizedBox(height: 16),
                        Text(
                          '${NumberFormat.decimalPattern('ru').format(fee.amount)} ₸',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('${fee.academicYear} · ${l10n.perYear}'),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _message(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 56, color: AppColors.primary),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
