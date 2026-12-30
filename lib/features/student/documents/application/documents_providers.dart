import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/data_source.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../maintenance/application/maintenance_controller.dart';
import '../data/api_documents_repository.dart';
import '../data/document_file_store.dart';
import '../data/mock_documents_repository.dart';
import '../data/secure_signing_session_store.dart';
import '../domain/document_models.dart';
import '../domain/documents_repository.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>((ref) {
  if (DataSourceConfig.isExplicitDemo) return MockDocumentsRepository();
  return ApiDocumentsRepository(ref.watch(apiHandlerProvider));
});

/// Показывать ли пометку о демо-данных.
final documentsDemoProvider = Provider<bool>(
  (ref) => ref.watch(documentsRepositoryProvider) is MockDocumentsRepository,
);

final documentFilesProvider = Provider<DocumentFiles>(
  (ref) => DocumentFileStore(),
);

final signingSessionStoreProvider = Provider<SigningSessionStore>(
  (ref) => SecureSigningSessionStore(baseUrl: AppConfig.apiBaseUrl),
);

/// Чья учётная запись открыта. Читается в момент обращения, а не наблюдается:
/// при выходе раздел очищает `invalidateUserSessionCache`.
final documentsAccountProvider = Provider<String? Function()>(
  (ref) => () {
    final name = ref.read(authStateProvider).user?.username?.trim();
    return name == null || name.isEmpty ? null : name;
  },
);

/// Переводит момент UTC во время кампуса.
final documentsCampusTimeProvider = Provider<DateTime Function(DateTime)>((
  ref,
) {
  final config = ref.watch(maintenanceProvider.notifier);
  final offset = ref.watch(
    maintenanceProvider.select((_) => config.campusOffsetMinutes),
  );
  if (offset == null) return (moment) => moment.toLocal();
  return (moment) => moment.toUtc().add(Duration(minutes: offset));
});

/// Текущий год кампуса: у дат других лет год пишется.
final documentsYearProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(documentsCampusTimeProvider)(DateTime.now()).year,
);

final documentsSummaryProvider = FutureProvider.autoDispose<DocumentsSummary>(
  (ref) => ref.watch(documentsRepositoryProvider).fetchSummary(),
  retry: (_, _) => null,
);

final documentServicesProvider = FutureProvider.autoDispose<ServiceList>(
  (ref) => ref.watch(documentsRepositoryProvider).fetchServices(),
  retry: (_, _) => null,
);

/// Форма услуги: шаблон или, если заполнен `examKind`, апелляция и пересдача.
typedef ServiceFormKey = ({String templateId, String? examKind});

final serviceFormProvider = FutureProvider.autoDispose
    .family<DocumentForm, ServiceFormKey>((ref, key) {
      final repository = ref.watch(documentsRepositoryProvider);
      final exam = key.examKind;
      return exam == null
          ? repository.fetchForm(key.templateId)
          : repository.fetchExamForm(exam);
    }, retry: (_, _) => null);

final documentProvider = FutureProvider.autoDispose
    .family<StudentDocument, String>(
      (ref, id) => ref.watch(documentsRepositoryProvider).fetchDocument(id),
      retry: (_, _) => null,
    );

final ecpStateProvider = FutureProvider.autoDispose<EcpState>(
  (ref) => ref.watch(documentsRepositoryProvider).fetchEcpState(),
  retry: (_, _) => null,
);

/// Загруженные страницы одного раздела «Моих документов».
class DocumentSectionData {
  const DocumentSectionData({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final List<StudentDocument> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;
  final bool moreFailed;
}

final documentSectionProvider = AsyncNotifierProvider.autoDispose
    .family<DocumentSectionController, DocumentSectionData, DocumentSection>(
      DocumentSectionController.new,
      retry: (_, _) => null,
    );

class DocumentSectionController extends AsyncNotifier<DocumentSectionData> {
  DocumentSectionController(this.section);

  final DocumentSection section;

  @override
  Future<DocumentSectionData> build() async {
    final page = await ref
        .watch(documentsRepositoryProvider)
        .fetchDocuments(section);
    return DocumentSectionData(
      items: page.items,
      page: 1,
      hasMore: page.pageSize < page.totalCount,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        current.loadingMore ||
        !current.hasMore) {
      return;
    }
    DocumentSectionData copy({bool loading = false, bool failed = false}) =>
        DocumentSectionData(
          items: current.items,
          page: current.page,
          hasMore: true,
          loadingMore: loading,
          moreFailed: failed,
        );
    final loading = copy(loading: true);
    state = AsyncData(loading);
    // Обновление списка во время догрузки важнее: старая страница отбрасывается.
    bool isCurrent() => ref.mounted && identical(state.value, loading);
    try {
      final next = current.page + 1;
      final page = await ref
          .read(documentsRepositoryProvider)
          .fetchDocuments(section, page: next);
      if (!isCurrent()) return;
      final known = {for (final item in current.items) item.id};
      state = AsyncData(
        DocumentSectionData(
          items: [
            ...current.items,
            // Новый документ сверху сдвигает страницы.
            for (final item in page.items)
              if (known.add(item.id)) item,
          ],
          page: next,
          hasMore: next * page.pageSize < page.totalCount,
        ),
      );
    } catch (_) {
      if (isCurrent()) state = AsyncData(copy(failed: true));
    }
  }
}
