import 'package:flutter/material.dart';

import '../data/api_program_repository.dart';
import '../data/models/education_program.dart';
// import '../data/mock_program_repository.dart';
import '../domain/program_repository.dart';
import 'program_details_screen.dart';
import '../../../core/network/api_client.dart';

class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key});

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  late final ApiClient _apiClient = ApiClient();

  late final ProgramRepository _repository = ApiProgramRepository(
    _apiClient.dio,
  );

  final TextEditingController _searchController = TextEditingController();

  late Future<List<EducationProgram>> _programsFuture;

  String _searchQuery = '';
  String _selectedCategory = 'Все направления';

  @override
  void initState() {
    super.initState();

    // Загружаем данные один раз при создании экрана.
    _programsFuture = _repository.getPrograms();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EducationProgram> _filterPrograms(List<EducationProgram> programs) {
    return programs.where((program) {
      final query = _searchQuery.toLowerCase();

      final matchesSearch =
          program.name.toLowerCase().contains(query) ||
          program.code.toLowerCase().contains(query);

      final matchesCategory =
          _selectedCategory == 'Все направления' ||
          program.category == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  void _reloadPrograms() {
    setState(() {
      _programsFuture = _repository.getPrograms();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Образовательные программы')),
      body: FutureBuilder<List<EducationProgram>>(
        future: _programsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 52,
                      color: Colors.grey,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Не удалось загрузить программы',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Проверьте подключение к серверу.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    FilledButton.icon(
                      onPressed: _reloadPrograms,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          final programs = snapshot.data ?? [];

          final categories = [
            'Все направления',
            ...programs.map((p) => p.category).toSet(),
          ];

          final filtered = _filterPrograms(programs);

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Демонстрационные данные',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Поиск по названию или коду',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim();
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Направление обучения',
                      border: OutlineInputBorder(),
                    ),
                    items: categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Найдено программ: ${filtered.length}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),

                  const SizedBox(height: 16),

                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Программы не найдены')),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isWide ? 2 : 1,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 145,
                      ),
                      itemBuilder: (context, index) {
                        return _ProgramCard(program: filtered[index]);
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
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
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProgramDetailsScreen(program: program),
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
                style: const TextStyle(
                  color: Color(0xFF2456B8),
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                program.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Spacer(),

              Text(
                program.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
