
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/programs/application/program_providers.dart';
import 'package:flutter_application_1/features/admissions/programs/domain/education_program.dart';

class ProgramDetailsScreen extends ConsumerWidget {
  final String programId;

  const ProgramDetailsScreen({
    super.key,
    required this.programId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programAsync = ref.watch(
      programDetailsProvider(programId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('О программе'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(programDetailsProvider(programId));
            },
          ),
        ],
      ),
      body: programAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Не удалось загрузить программу',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(
                      programDetailsProvider(programId),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
        data: (program) => _ProgramContent(program: program),
      ),
    );
  }
}

class _ProgramContent extends StatelessWidget {
  final EducationProgram program;

  const _ProgramContent({required this.program});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 48,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      program.code,
                      style: const TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      program.name.isEmpty
                          ? 'Образовательная программа'
                          : program.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      program.educationLevelName,
                      style: const TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              _InfoSection(
                title: 'Описание программы',
                icon: Icons.description_outlined,
                value: program.description,
              ),

              _InfoSection(
                title: 'Учебный год',
                icon: Icons.calendar_today_outlined,
                value: program.academicYear,
              ),

              _InfoSection(
                title: 'Языковое направление',
                icon: Icons.language_outlined,
                value: program.languageTrack,
              ),

              _InfoSection(
                title: 'Профильные предметы',
                icon: Icons.menu_book_outlined,
                value: program.profileSubjects,
              ),

              _InfoSection(
                title: 'Тип экзамена',
                icon: Icons.assignment_outlined,
                value: program.examType,
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _ScoreCard(
                      title: 'Платное',
                      score: program.minScorePaid,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScoreCard(
                      title: 'Грант',
                      score: program.minScoreGrant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Минимальные баллы и условия '
                          'поступления публикуются '
                          'приёмной комиссией университета.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? value;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    if (value == null ||
        value!.trim().isEmpty ||
        value == 'NONE') {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final String title;
  final double? score;

  const _ScoreCard({
    required this.title,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final scoreText = score == null
        ? '—'
        : score! % 1 == 0
            ? score!.toInt().toString()
            : score.toString();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              scoreText,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Минимальный балл',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
