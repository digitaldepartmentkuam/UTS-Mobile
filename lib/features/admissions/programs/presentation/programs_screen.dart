
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/programs/application/program_providers.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/programs_page.dart';

import 'program_details_screen.dart';

class ProgramsScreen extends ConsumerStatefulWidget {
  const ProgramsScreen({super.key});

  @override
  ConsumerState<ProgramsScreen> createState() =>
      _ProgramsScreenState();
}

class _ProgramsScreenState extends ConsumerState<ProgramsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';
  String _selectedLevel = 'all';
  int _page = 1;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retryLoading() {
    ref.invalidate(programsProvider(_page));
  }

  Future<void> _refresh() async {
    ref.invalidate(programsProvider(_page));
    try {
      await ref.read(programsProvider(_page).future);
    } catch (_) {
      // Ошибка отображается через AsyncValue.
    }
  }

  List<EducationProgram> _filter(
    List<EducationProgram> programs,
  ) {
    final query = _searchQuery.toLowerCase();

    return programs.where((program) {
      final matchesSearch =
          program.name.toLowerCase().contains(query) ||
          program.code.toLowerCase().contains(query);

      final matchesLevel =
          _selectedLevel == 'all' ||
          program.educationLevel.toLowerCase() == _selectedLevel;

      return matchesSearch && matchesLevel;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final programsAsync = ref.watch(programsProvider(_page));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Образовательные программы'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh),
            onPressed: _retryLoading,
          ),
        ],
      ),
      body: programsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => _buildError(error),
        data: _buildContent,
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 56,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'Не удалось загрузить программы',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Проверьте подключение к серверу UTS '
              'и попробуйте снова.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _retryLoading,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(ProgramsPage data) {
    final filtered = _filter(data.items);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.school_outlined,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Образовательные программы UTS',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Поиск по названию или коду',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Очистить поиск',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value.trim();
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        key: ValueKey(_selectedLevel),
                        initialValue: _selectedLevel,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Уровень образования',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('Все уровни'),
                          ),
                          DropdownMenuItem(
                            value: 'bachelor',
                            child: Text('Бакалавриат'),
                          ),
                          DropdownMenuItem(
                            value: 'master',
                            child: Text('Магистратура'),
                          ),
                          DropdownMenuItem(
                            value: 'doctorate',
                            child: Text('Докторантура'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            _selectedLevel = value;
                          });
                        },
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'Программ на странице: ${filtered.length}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Всего программ: ${data.totalCount}',
                        style: const TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 16),

                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              'Программы не найдены',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics:
                              const NeverScrollableScrollPhysics(),
                          itemCount: filtered.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isWide ? 2 : 1,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 160,
                          ),
                          itemBuilder: (context, index) {
                            return _ProgramCard(
                              program: filtered[index],
                            );
                          },
                        ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _page > 1
                                ? () {
                                    setState(() {
                                      _page--;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left),
                            label: const Text('Назад'),
                          ),
                          Text('Страница ${data.pageNumber}'),
                          OutlinedButton.icon(
                            onPressed: data.hasMore
                                ? () {
                                    setState(() {
                                      _page++;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right),
                            label: const Text('Далее'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      if (_searchQuery.isNotEmpty ||
                          _selectedLevel != 'all')
                        const Text(
                          'Поиск и фильтр применяются '
                          'только к текущей странице.',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProgramCard extends StatelessWidget {
  final EducationProgram program;

  const _ProgramCard({required this.program});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProgramDetailsScreen(
                programId: program.id,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                program.code,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                program.name.isEmpty
                    ? 'Без названия'
                    : program.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Spacer(),

              Row(
                children: [
                  const Icon(
                    Icons.school_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      program.educationLevelName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
