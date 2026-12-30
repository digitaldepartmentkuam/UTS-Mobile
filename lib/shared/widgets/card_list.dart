// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'student_glass_card.dart';

/// Заголовок группы над [CardList].
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
    ),
  );
}

/// Строки одной карточкой, с тонкими разделителями.
class CardList extends StatelessWidget {
  const CardList({super.key, required this.children, this.dividerIndent = 14});

  final List<Widget> children;

  /// Отступ разделителя слева: у строк с иконкой он начинается от текста.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) => StudentGlassCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0)
            Divider(
              height: 1,
              indent: dividerIndent,
              endIndent: 14,
              color: AppColors.divider,
            ),
          child,
        ],
      ],
    ),
  );
}
