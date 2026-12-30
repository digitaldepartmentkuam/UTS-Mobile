import 'package:material_ui/material_ui.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../l10n/localization_extensions.dart';
import '../../../../../l10n/localized_formatters.dart';
import '../../domain/remote_course.dart';
import '../remote_course_formatters.dart';
import 'remote_course_layout.dart';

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
    final completed = progress != null && course.accepted == course.total;
    final accent = completed
        ? remoteStatusColor(context, AssignmentStatus.accepted)
        : remoteAccent(context);
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.brightness == Brightness.dark
          ? theme.colorScheme.onSurfaceVariant
          : AppColors.textSecondary,
    );
    final label = progress == null
        ? l.remoteEmptyWork
        : l.remoteProgress(
            localizedNumber(context, course.accepted),
            localizedNumber(context, course.total),
            localizedNumber(context, (100 * progress).round()),
          );
    return RemoteGlassCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: completed
                          ? accent.withValues(alpha: .14)
                          : AppColors.primary.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.school_outlined, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      subject,
                      maxLines: fullTitle ? null : 2,
                      overflow: fullTitle ? null : TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      color: remoteAccent(context),
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l.remoteSemester(localizedNumber(context, course.semester)),
                style: metaStyle,
              ),
              if (course.teacher.isNotEmpty)
                Text(course.teacher, style: metaStyle),
              const SizedBox(height: 12),
              Text(label, style: metaStyle),
              if (progress != null) ...[
                const SizedBox(height: 6),
                remoteProgressBar(value: progress, label: label, color: accent),
                if (completed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l.remoteComplete,
                      style: metaStyle?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
