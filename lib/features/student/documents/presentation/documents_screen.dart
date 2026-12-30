import 'dart:async';

// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../l10n/localized_formatters.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/card_list.dart';
import '../../../../shared/widgets/fold_groups.dart';
import '../../../../shared/widgets/student_glass_card.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../application/signing_controller.dart';
import '../domain/document_models.dart';
import 'documents_labels.dart';
import 'documents_navigation.dart';
import 'ecp_screen.dart';
import 'signing_screen.dart';
import 'widgets/document_elements.dart';

enum _Tab { services, mine }

/// «Документы»: что можно заказать и что уже заказано.
class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen>
    with WidgetsBindingObserver {
  /// `null` — ещё не известно, ждёт ли что-нибудь подписи.
  _Tab? _tab;

  /// Начатую подпись показываем, только когда сервер ответил, что она жива.
  bool _signingChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_checkSigning());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Пока приложение было свёрнуто, документы могли подписать.
    ref
      ..invalidate(documentSectionProvider)
      ..invalidate(ecpStateProvider);
    unawaited(_checkSigning());
  }

  /// Операция могла закончиться без приложения: такую контроллер уберёт сам.
  Future<void> _checkSigning() async {
    try {
      final session = await ref.read(signingProvider.future);
      if (session != null && mounted) {
        final result = await ref.read(signingProvider.notifier).poll();
        if (mounted && result != null) _tellResult(session, result);
      }
    } catch (_) {
      // Состояние неизвестно: пусть студент сможет вернуться к операции.
    }
    if (mounted) setState(() => _signingChecked = true);
  }

  /// Подпись закончилась без экрана подписи: сказать, чем. Причину отказа
  /// сервер присылает один раз. Про истёкшую операцию молчим: её исход
  /// неизвестен, а документ в списке покажет настоящее состояние.
  void _tellResult(SigningSession session, SigningOperation result) {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final l = context.l10n;
    final text = switch (result.status) {
      SigningStatus.signed =>
        session.documentId == null
            ? l.documentsBindingSigned
            : l.documentsSigningSigned,
      SigningStatus.failed => [
        l.documentsSigningFailed,
        ?result.error,
      ].join('. '),
      SigningStatus.cancelled => l.documentsSigningCancelled,
      _ => null,
    };
    if (text != null) showDocumentsMessage(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final summary = ref.watch(documentsSummaryProvider);
    final counts = summary.hasError ? null : summary.value;
    if (_tab == null && !summary.isLoading) {
      _tab = (counts?.waiting ?? 0) > 0 ? _Tab.mine : _Tab.services;
    }
    final active = ref.watch(signingProvider).value;
    final session = _signingChecked ? active : null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l.documentsTitle)),
      body: _tab == null
          ? const AppStateView.loading(compact: false)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: StudentGlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _segment(
                            _Tab.services,
                            l.documentsTabServices,
                            counts?.newServices ?? 0,
                          ),
                          const SizedBox(width: 4),
                          _segment(
                            _Tab.mine,
                            l.documentsTabMine,
                            counts?.waiting ?? 0,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (ref.watch(documentsDemoProvider))
                  Text(
                    l.gradesDemo,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.warningText,
                    ),
                  ),
                if (session != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: _UnfinishedSigning(session),
                  ),
                Expanded(
                  child: _tab == _Tab.services
                      ? const _ServicesTab()
                      : _MineTab(
                          onOpenServices: () =>
                              setState(() => _tab = _Tab.services),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _segment(_Tab tab, String label, int count) {
    final selected = _tab == tab;
    final color = selected ? AppColors.onPrimary : AppColors.text;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key('documents-tab-${tab.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _tab = tab),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Text(
                count > 0 ? '$label · ${localizedNumber(context, count)}' : label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Приложение закрыли посреди подписи: вернуться можно отсюда.
class _UnfinishedSigning extends StatelessWidget {
  const _UnfinishedSigning(this.session);

  final SigningSession session;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final binding = session.documentId == null;
    return StudentGlassCard(
      color: AppColors.primaryContainer,
      child: ListTile(
        key: const Key('documents-unfinished-signing'),
        leading: const Icon(Icons.draw_outlined),
        title: Text(
          binding ? l.documentsBindingUnfinished : l.documentsSigningUnfinished,
        ),
        subtitle: session.title.isEmpty
            ? null
            : Text(
                session.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => SigningScreen(
              documentId: session.documentId,
              title: session.title,
            ),
          ),
        ),
      ),
    );
  }
}

class _ServicesTab extends ConsumerStatefulWidget {
  const _ServicesTab();

  @override
  ConsumerState<_ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends ConsumerState<_ServicesTab> {
  /// Поиск нужен, только когда список не помещается на экран.
  static const _searchFrom = 9;

  final _search = TextEditingController();
  bool _reported = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Список показан: число на плитке исчезнет, метки «Новое» останутся.
  void _reportShown() {
    if (_reported) return;
    _reported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final container = ProviderScope.containerOf(context, listen: false);
      unawaited(
        container
            .read(documentsRepositoryProvider)
            .markSeen(null)
            .then<void>(
              (_) => container.invalidate(documentsSummaryProvider),
              onError: (Object _) {},
            ),
      );
    });
  }

  Future<void> _refresh() async {
    _reported = false;
    ref.invalidate(documentServicesProvider);
    try {
      await ref.read(documentServicesProvider.future);
    } catch (_) {
      // The provider state already shows the failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final services = ref.watch(documentServicesProvider);
    return services.when(
      loading: () => const AppStateView.loading(compact: false),
      error: (error, _) => DocumentsErrorView(
        error: error,
        onRetry: () => ref.invalidate(documentServicesProvider),
      ),
      data: (list) {
        if (!services.isLoading) _reportShown();
        final searchable = list.items.length >= _searchFrom;
        final query = searchable ? _search.text.trim().toLowerCase() : '';
        final groups = groupServices(
          list.items.where(
            (item) =>
                item.title.toLowerCase().contains(query) ||
                (item.exam?.subjectName.toLowerCase().contains(query) ?? false),
          ),
        );
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            key: const PageStorageKey('documents-services'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: documentsPagePadding(context),
            children: [
              if (list.partial) DocumentsNotice(title: l.documentsPartial),
              if (searchable)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    key: const Key('documents-search'),
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l.documentsSearch,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
              if (groups.isEmpty)
                AppStateView(
                  icon: Icons.inbox_outlined,
                  title: query.isEmpty
                      ? l.documentsNoServices
                      : l.documentsNoMatches,
                ),
              FoldGroups(
                expandAll: query.isNotEmpty,
                groups: [
                  for (final MapEntry(key: group, value: items)
                      in groups.entries)
                    _group(group, items),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  FoldGroup _group(ServiceGroup group, List<DocumentService> items) {
    final l = context.l10n;
    final (title, icon) = switch (group) {
      ServiceGroup.fresh => (l.documentsGroupNew, Icons.auto_awesome_outlined),
      ServiceGroup.certificates => (
        l.documentsGroupCertificates,
        Icons.verified_outlined,
      ),
      ServiceGroup.applications => (
        l.documentsGroupApplications,
        Icons.description_outlined,
      ),
      ServiceGroup.unavailable => (
        l.documentsGroupUnavailable,
        Icons.lock_clock_outlined,
      ),
    };
    return FoldGroup(
      id: group.name,
      title: title,
      icon: icon,
      color: AppColors.primary,
      count: items.length,
      dividerIndent: DocumentsRow.textIndent,
      children: [for (final item in items) _service(item)],
    );
  }

  Widget _service(DocumentService service) {
    final l = context.l10n;
    final until = service.until;
    final lines = [
      if (service.exam?.subjectName case final name? when name.isNotEmpty) name,
      if (!service.available)
        serviceBlockLabel(context, service)
      else if (until != null)
        l.documentsUntil(documentsMoment(context, ref, until)),
    ];
    return DocumentsRow(
      key: ValueKey('documents-service-${service.key}'),
      icon: documentKindIcon(service.kind),
      iconColor: AppColors.primary,
      title: service.title,
      details: [
        for (final line in lines)
          Text(
            line,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: documentsSecondaryStyle,
          ),
      ],
      onTap: service.available
          ? () => openDocumentService(context, service)
          : null,
    );
  }
}

class _MineTab extends ConsumerStatefulWidget {
  const _MineTab({required this.onOpenServices});

  final VoidCallback onOpenServices;

  @override
  ConsumerState<_MineTab> createState() => _MineTabState();
}

class _MineTabState extends ConsumerState<_MineTab> {
  Future<void> _refresh() async {
    ref
      ..invalidate(documentSectionProvider)
      ..invalidate(ecpStateProvider)
      ..invalidate(documentsSummaryProvider);
    try {
      await Future.wait([
        for (final section in DocumentSection.values)
          ref.read(documentSectionProvider(section).future),
      ]);
    } catch (_) {
      // The sections already show their failures.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sections = {
      for (final section in DocumentSection.values)
        section: ref.watch(documentSectionProvider(section)),
    };
    final states = sections.values;
    // Привязанная ЭЦП внимания не требует, её место внизу.
    final ecp = ref.watch(ecpStateProvider);
    final ecpFirst =
        !ecp.hasError &&
        ecp.value?.enabled == true &&
        ecp.value?.canSign == false;
    final empty = states.every(
      (state) => !state.hasError && state.value?.items.isEmpty == true,
    );
    if (states.any((state) => state.isLoading && !state.hasValue)) {
      return const AppStateView.loading(compact: false);
    }
    // Ни один раздел не загрузился: одна ошибка вместо четырёх одинаковых.
    if (states.every((state) => state.hasError)) {
      return DocumentsErrorView(
        error: states.first.error!,
        onRetry: () => ref.invalidate(documentSectionProvider),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        key: const PageStorageKey('documents-mine'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: documentsPagePadding(context),
        children: [
          if (ecpFirst) const _EcpCard(),
          if (empty)
            AppStateView(
              key: const Key('documents-empty'),
              icon: Icons.description_outlined,
              title: l.documentsNone,
              actionLabel: l.documentsOpenServices,
              onAction: widget.onOpenServices,
            ),
          FoldGroups(
            groups: [
              for (final MapEntry(key: section, value: state)
                  in sections.entries)
                if (!state.hasError && state.requireValue.items.isNotEmpty)
                  _group(section, state.requireValue),
            ],
          ),
          // Ошибку раздела свёрнутая группа спрятала бы.
          for (final MapEntry(key: section, value: state) in sections.entries)
            if (state.hasError) ...[
              SectionHeading(_look(section).$1),
              DocumentsErrorView(
                error: state.error!,
                compact: true,
                onRetry: () =>
                    ref.invalidate(documentSectionProvider(section)),
              ),
            ],
          if (!ecpFirst) const _EcpCard(),
        ],
      ),
    );
  }

  (String, IconData) _look(DocumentSection section) {
    final l = context.l10n;
    return switch (section) {
      DocumentSection.waiting => (
        l.documentsSectionWaiting,
        Icons.draw_outlined,
      ),
      DocumentSection.active => (
        l.documentsSectionActive,
        Icons.timelapse_rounded,
      ),
      DocumentSection.done => (l.documentsSectionDone, Icons.check_rounded),
      DocumentSection.closed => (
        l.documentsSectionClosed,
        Icons.archive_outlined,
      ),
    };
  }

  FoldGroup _group(DocumentSection section, DocumentSectionData data) {
    final (title, icon) = _look(section);
    return FoldGroup(
      id: section.name,
      title: title,
      icon: icon,
      color: switch (section) {
        DocumentSection.waiting => AppColors.warning,
        DocumentSection.active => AppColors.primary,
        DocumentSection.done => AppColors.success,
        DocumentSection.closed => AppColors.textSecondary,
      },
      // Пока загружены не все страницы, точного числа нет.
      count: data.hasMore ? null : data.items.length,
      dividerIndent: DocumentsRow.textIndent,
      children: [
        for (final document in data.items) _document(document),
        if (data.hasMore) _more(section, data),
      ],
    );
  }

  /// Состояние и у кого документ, а если ни у кого — дата.
  /// Причина отказа и код — внутри документа.
  Widget _document(StudentDocument document) {
    final l = context.l10n;
    final created = document.createdAt;
    // Обычное состояние уже окрасила группа, в строках видно только важное.
    final stands =
        document.canSign || document.status == DocumentStatus.rejected;
    // Одинаковые готовые справки различает только дата.
    final note =
        documentCurrentSigner(document) ??
        (created == null ? null : documentsMoment(context, ref, created));
    return DocumentsRow(
      key: ValueKey('documents-item-${document.id}'),
      icon: documentKindIcon(document.kind),
      title: documentTitle(l, document),
      details: [
        Text.rich(
          TextSpan(
            text: documentStatusLabel(l, document),
            style: documentsSecondaryStyle.copyWith(
              fontWeight: FontWeight.w600,
              color: stands
                  ? documentsTextColor(documentStatusColor(document))
                  : null,
            ),
            children: [
              if (note != null)
                TextSpan(
                  text: ' · $note',
                  style: documentsSecondaryStyle.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
      onTap: () => openDocument(context, document.id),
    );
  }

  Widget _more(DocumentSection section, DocumentSectionData data) => TextButton(
    key: ValueKey('documents-more-${section.name}'),
    onPressed: data.loadingMore
        ? null
        : ref.read(documentSectionProvider(section).notifier).loadMore,
    child: data.loadingMore
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(
            data.moreFailed
                ? context.l10n.studentUiRetry
                : context.l10n.documentsMore,
          ),
  );
}

/// «Моя ЭЦП» с состоянием: видно до того, как подпись понадобится.
class _EcpCard extends ConsumerWidget {
  const _EcpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ecp = ref.watch(ecpStateProvider);
    final state = ecp.hasError ? null : ecp.value;
    final color = state == null
        ? AppColors.textSecondary
        : ecpStateColor(state);
    return CardList(
      children: [
        ListTile(
          key: const Key('documents-ecp'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          horizontalTitleGap: 12,
          leading: DocumentsIconTile(Icons.key_outlined, color: color),
          title: Text(
            l.documentsEcpTitle,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          subtitle: state == null
              ? null
              : Text(
                  ecpStateLabel(l, state),
                  style: documentsSecondaryStyle.copyWith(
                    color: documentsTextColor(color),
                  ),
                ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const EcpScreen()),
          ),
        ),
      ],
    );
  }
}
