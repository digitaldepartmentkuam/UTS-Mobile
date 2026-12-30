// Material is the API of the app theme and controls.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../../../shared/widgets/card_list.dart';
import '../../../../shared/widgets/universal_app_bar.dart';
import '../application/documents_providers.dart';
import '../domain/document_models.dart';
import 'documents_labels.dart';
import 'signing_screen.dart';
import 'widgets/document_elements.dart';

/// «Моя ЭЦП»: привязана ли, на кого и что мешает подписывать.
class EcpScreen extends ConsumerWidget {
  const EcpScreen({super.key, this.forDocument = false});

  /// Открыт перед подписью: после привязки закрывается с `true`.
  final bool forDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final ecp = ref.watch(ecpStateProvider);
    if (forDocument) {
      ref.listen(ecpStateProvider, (_, next) {
        final ready = !next.isLoading && next.value?.canSign == true;
        if (ready && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop(true);
        }
      });
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(title: Text(l.documentsEcpTitle)),
      body: ecp.when(
        loading: () => const AppStateView.loading(compact: false),
        error: (error, _) => DocumentsErrorView(
          error: error,
          onRetry: () => ref.invalidate(ecpStateProvider),
        ),
        data: (state) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(ecpStateProvider);
            try {
              await ref.read(ecpStateProvider.future);
            } catch (_) {
              // The provider state already shows the failure.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: documentsPagePadding(context),
            children: _content(context, ref, state),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, EcpState state) {
    final l = context.l10n;
    if (!state.enabled) {
      return [
        AppStateView(icon: Icons.key_off_outlined, title: l.documentsSignOff),
      ];
    }
    final confirmed = state.binding == EcpBindingState.confirmed;
    final bad =
        state.binding == EcpBindingState.rejected ||
        state.binding == EcpBindingState.mismatch;
    final boundAt = state.boundAt;
    return [
      DocumentsHero(
        key: Key('documents-ecp-${state.binding.name}'),
        icon: confirmed
            ? Icons.verified_user_outlined
            : state.binding == EcpBindingState.pending
            ? Icons.hourglass_empty
            : Icons.key_outlined,
        color: ecpStateColor(state),
        title: ecpStateLabel(l, state),
        // Что именно не так, знает только сервер; его текст по-русски.
        lines: [
          if (state.binding == EcpBindingState.none)
            l.documentsEcpNeeded
          else if (!confirmed)
            ?state.text,
        ],
      ),
      if (state.ownerName != null || boundAt != null)
        CardList(
          dividerIndent: DocumentsRow.textIndent,
          children: [
            if (state.ownerName case final owner?)
              DocumentsValue(
                icon: Icons.person_outline,
                label: l.documentsEcpOwner,
                value: owner,
              ),
            if (boundAt != null)
              DocumentsValue(
                icon: Icons.event_outlined,
                label: l.documentsEcpBoundAt,
                value: documentsMoment(context, ref, boundAt),
              ),
          ],
        ),
      if (state.binding.canBind)
        DocumentsButton(
          key: const Key('documents-ecp-bind'),
          label: bad ? l.documentsEcpRebind : l.documentsEcpBind,
          icon: Icons.link,
          onPressed: () => Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const SigningScreen()),
          ),
        ),
    ];
  }
}
