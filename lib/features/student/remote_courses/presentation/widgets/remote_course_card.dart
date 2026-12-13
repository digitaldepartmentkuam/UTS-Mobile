import 'package:flutter/material.dart';

import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../../../../shared/widgets/student_glass_card.dart';
import '../../domain/remote_course.dart';

class RemoteCourseCard extends StatelessWidget {
  const RemoteCourseCard({
    super.key,
    required this.course,
    required this.subject,
    this.onTap,
    this.fullTitle = false,
  });

  final RemoteCourse course;
  final String subject;
  final VoidCallback? onTap;
  final bool fullTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final progress = course.progress;
    final label = progress == null
        ? l.remoteEmptyWork
        : l.remoteProgress(
            localizedNumber(context, course.accepted),
            localizedNumber(context, course.total),
            localizedNumber(context, (100 * progress).round()),
          );
    return StudentGlassCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.school_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      subject,
                      maxLines: fullTitle ? null : 2,
                      overflow: fullTitle ? null : TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                [
                  if (course.teacher.isNotEmpty) course.teacher,
                  l.remoteSemester(localizedNumber(context, course.semester)),
                ].join(' · '),
              ),
              const SizedBox(height: 8),
              Text(label, style: theme.textTheme.bodySmall),
              if (progress != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: progress, semanticsLabel: label),
                if (course.accepted == course.total)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(l.remoteComplete),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
