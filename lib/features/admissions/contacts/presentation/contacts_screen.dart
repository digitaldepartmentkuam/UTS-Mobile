import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  static const _blue = AppColors.primary;

  static const _buildings = [
    (
      number: '№1',
      address: 'ул. М. Ауэзова, 189а',
      description:
          'Администрация, гуманитарно-педагогический '
          'и экономический факультеты',
    ),
    (
      number: '№2',
      address: 'ул. М. Ауэзова, 189а',
      description: 'Инженерно-экологический факультет',
    ),
    (
      number: '№3',
      address: 'ул. Ауельбекова, 106',
      description: 'Юридический факультет',
    ),
    (number: '№4', address: 'ул. Пушкина, 11а', description: 'Военная кафедра'),
    (number: '№5', address: 'ул. Абая, 139а', description: 'Учебный корпус'),
    (
      number: '№6',
      address: 'ул. Темирбекова, 49',
      description: 'Учебный корпус',
    ),
  ];

  Future<void> _openUrl(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        throw Exception('Не удалось открыть ссылку');
      }
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть приложение')),
      );
    }
  }

  void _call(BuildContext context) {
    _openUrl(context, Uri(scheme: 'tel', path: '+77085791208'));
  }

  void _openMap(BuildContext context, String address) {
    final query = 'Кокшетау, $address';

    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });

    _openUrl(context, uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Контакты')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildCallCenter(context),

                const SizedBox(height: 24),

                Text(
                  'Наши корпуса',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                for (final building in _buildings)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.apartment_outlined,
                                color: _blue,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Корпус ${building.number}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          Text(building.address),

                          const SizedBox(height: 6),

                          Text(
                            building.description,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),

                          const SizedBox(height: 12),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () =>
                                  _openMap(context, building.address),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Открыть на карте'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                _buildUniversityPhones(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCallCenter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.support_agent, color: Colors.white, size: 36),

          const SizedBox(height: 12),

          const Text(
            'Call-центр',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            '+7 708 579 12 08',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: () => _call(context),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _blue,
            ),
            icon: const Icon(Icons.phone),
            label: const Text('Позвонить'),
          ),
        ],
      ),
    );
  }

  Widget _buildUniversityPhones() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Телефоны университета',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 12),

            Text('25-42-59'),
            Text('25-29-78'),
            Text('25-66-70'),
            Text('25-58-02'),
          ],
        ),
      ),
    );
  }
}
