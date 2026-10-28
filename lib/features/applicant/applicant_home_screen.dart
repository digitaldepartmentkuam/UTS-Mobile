import 'package:flutter/material.dart';

import 'presentation/programs_screen.dart';
import 'presentation/documents_screen.dart';
import 'presentation/contacts_screen.dart';

class ApplicantHomeScreen extends StatelessWidget {
  const ApplicantHomeScreen({super.key});

  static const Color primaryColor = Color(0xFF2456B8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Абитуриент',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWelcomeBanner(),

                      const SizedBox(height: 28),

                      Text(
                        'Поступление',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 16),

                      _buildGrid(context, isWide),

                      const SizedBox(height: 24),

                      _buildInfoCard(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ПОСТУПЛЕНИЕ В УНИВЕРСИТЕТ',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Твой путь начинается здесь',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 12),

          Text(
            'Всё необходимое для будущих студентов '
            'в одном приложении.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),

          SizedBox(height: 12),

          Align(
            alignment: Alignment.centerRight,
            child: Icon(Icons.school_rounded, size: 60, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, bool isWide) {
    final items = [
      _ApplicantItem(
        'Образовательные программы',
        'Специальности и направления',
        Icons.menu_book_outlined,
      ),
      _ApplicantItem(
        'Стоимость обучения',
        'Информация об оплате',
        Icons.payments_outlined,
      ),
      _ApplicantItem(
        'Календарь поступления',
        'Важные даты',
        Icons.calendar_month_outlined,
      ),
      _ApplicantItem(
        'Документы',
        'Что необходимо для поступления',
        Icons.description_outlined,
      ),
      _ApplicantItem(
        'Общежитие',
        'Проживание и заселение',
        Icons.apartment_outlined,
      ),
      _ApplicantItem(
        'Контакты',
        'Приёмная комиссия',
        Icons.support_agent_outlined,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 3 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 170,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return _ApplicantCard(item: item);
      },
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: primaryColor),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Информация о поступлении будет '
              'обновляться после подключения '
              'официальных данных университета.',
              style: TextStyle(color: Color(0xFF24446F)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicantItem {
  final String title;
  final String subtitle;
  final IconData icon;

  const _ApplicantItem(this.title, this.subtitle, this.icon);
}

class _ApplicantCard extends StatelessWidget {
  final _ApplicantItem item;

  const _ApplicantCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (item.title == 'Образовательные программы') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProgramsScreen()),
            );
            return;
          }

          if (item.title == 'Документы') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DocumentsScreen()),
            );
            return;
          }

          if (item.title == 'Контакты') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactsScreen()),
            );
            return;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Раздел "${item.title}" пока в разработке')),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: ApplicantHomeScreen.primaryColor),
              ),

              const Spacer(),

              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
