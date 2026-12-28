import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../data/api_documents_repository.dart';
import '../data/document_pdf_store.dart';
import '../domain/documents_repository.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>(
  (ref) => ApiDocumentsRepository(ref.watch(apiHandlerProvider)),
);

final documentPdfStoreProvider = Provider<DocumentPdfStore>(
  (ref) => DocumentPdfStore(),
);
