
import 'package:flutter/material.dart';

import '../data/models/admission_document.dart';
import '../data/mock_documents_repository.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _repository = MockDocumentsRepository();

  late final Future<List<AdmissionDocument>> _documentsFuture;

  final Set<String> _checkedIds = {};

  @override
  void initState() {
    super.initState();
    _documentsFuture = _repository.getDocuments();
  }

  void _toggleDocument(String id, bool checked) {
    setState(() {
      if (checked) {
        _checkedIds.add(id);
      } else {
        _checkedIds.remove(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Документы для поступления'),
      ),
      body: FutureBuilder<List<AdmissionDocument>>(
        future: _documentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Не удалось загрузить документы'),
            );
          }

          final documents = snapshot.data ?? [];
          final checkedCount = documents
              .where((doc) => _checkedIds.contains(doc.id))
              .length;

          final progress = documents.isEmpty
              ? 0.0
              : checkedCount / documents.length;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: const Color(0xFFE8F0FF),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Color(0xFF2456B8),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Демонстрационный список. '
                              'Уточняйте официальный перечень '
                              'в приёмной комиссии.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Подготовлено: $checkedCount из ${documents.length}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),

                  const SizedBox(height: 12),

                  LinearProgressIndicator(value: progress),

                  const SizedBox(height: 20),

                  for (final document in documents)
                    Card(
                      child: CheckboxListTile(
                        value: _checkedIds.contains(document.id),
                        onChanged: (value) {
                          _toggleDocument(
                            document.id,
                            value ?? false,
                          );
                        },
                        title: Text(document.title),
                        subtitle: Text(document.description),
                        controlAffinity:
                            ListTileControlAffinity.leading,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
