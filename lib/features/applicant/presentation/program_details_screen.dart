
import 'package:flutter/material.dart';

import '../data/models/education_program.dart';

class ProgramDetailsScreen extends StatelessWidget {
  final EducationProgram program;

  const ProgramDetailsScreen({
    super.key,
    required this.program,
  });

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF2456B8);

    return Scaffold(
      appBar: AppBar(
        title: const Text('О программе'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 760,
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: primaryColor,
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
                        program.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                _InfoSection(
                  title: 'Направление обучения',
                  icon: Icons.category_outlined,
                  value: program.category,
                ),

                const SizedBox(height: 12),

                _InfoSection(
                  title: 'Описание программы',
                  icon: Icons.description_outlined,
                  value: program.description?.isNotEmpty == true
                      ? program.description!
                      : 'Описание пока не предоставлено.',
                ),

                const SizedBox(height: 24),

                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: primaryColor,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Демонстрационная информация. '
                            'Официальные условия поступления '
                            'будут добавлены после подключения '
                            'данных университета.',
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
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final String value;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF2456B8)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge,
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
