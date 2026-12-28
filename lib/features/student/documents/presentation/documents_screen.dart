import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/floating_glass_dock.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/documents.dart';
import 'document_screen.dart';
import 'document_ui.dart';
import 'new_document_screen.dart';

/// Документы студента: «ждут вашей подписи» сверху, ниже остальные.
class StudentDocumentsScreen extends ConsumerWidget {
  const StudentDocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final documents = ref.watch(documentsProvider);
    void reload() => ref.invalidate(documentsProvider);

    return Scaffold(
      appBar: UniversalAppBar(title: Text(l.docTitle)),
      body: documents.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => documentError(context, error, onRetry: reload),
        data: (overview) => RefreshIndicator(
          onRefresh: () => ref.refresh(documentsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              FloatingGlassDock.clearance(context),
            ),
            children: [
              FilledButton.icon(
                key: const Key('documents-new'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NewDocumentScreen(),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: Text(l.docNew),
              ),
              const SizedBox(height: 16),
              if (overview.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(l.docEmpty, textAlign: TextAlign.center),
                ),
              if (overview.waiting.isNotEmpty)
                _Section(title: l.docWaiting, items: overview.waiting),
              if (overview.others.isNotEmpty)
                _Section(title: l.docMine, items: overview.others),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});
  final String title;
  final List<UtsDocument> items;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        StudentGlassCard(
          child: Column(
            children: [
              for (final document in items)
                ListTile(
                  key: Key('document-${document.id}'),
                  title: Text(
                    document.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${documentStatusText(context, document.status)} · '
                    '${documentDate(document.createdAt)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DocumentScreen(id: document.id),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
