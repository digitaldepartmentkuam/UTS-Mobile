import 'dart:async';

import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/api_providers.dart';
import '../../auth/application/auth_controller.dart';
import 'support_hub_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../../shared/widgets/floating_glass_dock.dart';
import '../../../shared/widgets/student_glass_card.dart';
import '../../../shared/widgets/universal_app_bar.dart';
import '../application/support_providers.dart';
import '../domain/support_models.dart';
import '../domain/support_repository.dart';

Route<void> supportChatRoute() => MaterialPageRoute<void>(
  settings: const RouteSettings(name: '/support/chat'),
  builder: (_) => const SupportChatScreen(),
);

/// Чат с колл-центром. Опрашивает сервер, пока экран на виду; пока он закрыт,
/// о новом ответе сообщает push.
class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key});

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  StreamSubscription<int>? _sessionChanges;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _text.addListener(() => setState(() {}));
    _sessionChanges = ref.read(sessionCoordinatorProvider).generations.listen((
      _,
    ) {
      _text.clear();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sessionChanges?.cancel());
    _text.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref
        .read(supportChatProvider.notifier)
        .setActive(state == AppLifecycleState.resumed);
  }

  Future<void> _send() async {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    _text.clear();
    await ref.read(supportChatProvider.notifier).send(text);
  }

  Future<void> _confirmEnd() async {
    final l10n = context.l10n;
    final sessions = ref.read(sessionCoordinatorProvider);
    final generation = sessions.generation;
    final controller = ref.read(supportChatProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.check_circle_outline_rounded,
          size: 36,
          color: AppColors.primary,
        ),
        title: Text(l10n.supportChatEnd),
        content: Text(l10n.supportChatEndConfirm, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.supportCancel),
          ),
          FilledButton(
            key: const Key('support-end-confirm'),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.supportChatEndYes),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted && sessions.isCurrent(generation)) {
      await controller.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authStateProvider).status != AuthStatus.authenticated) {
      return const SupportHubScreen();
    }
    final l10n = context.l10n;
    final chat = ref.watch(supportChatProvider);
    final config = ref.watch(supportStateProvider).value;
    final active = chat.conversation != null && !chat.isClosed;
    final off = chat.disabled || (config != null && !config.enabled);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UniversalAppBar(
        title: Text(l10n.supportTitle),
        showSupport: false,
        showNotifications: false,
        actions: [
          if (active)
            PopupMenuButton<String>(
              key: const Key('support-menu'),
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.primary,
              ),
              color: Theme.of(context).brightness == Brightness.dark
                  ? Theme.of(context).colorScheme.surfaceContainer
                  : AppColors.background,
              surfaceTintColor: Colors.transparent,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              position: PopupMenuPosition.under,
              offset: const Offset(0, 4),
              onSelected: (_) => _confirmEnd(),
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  key: const Key('support-end'),
                  value: 'end',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l10n.supportChatEnd)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        // The student / applicant dock floats over this screen: keep the
        // composer above it.
        child: Padding(
          padding: EdgeInsets.only(bottom: FloatingGlassDock.barHeight + 10),
          child: switch (chat.status) {
            SupportChatStatus.loading when chat.messages.isEmpty =>
              const Center(child: CircularProgressIndicator()),
            SupportChatStatus.failed => _LoadFailed(
              failure: chat.failure,
              onRetry: () => ref.read(supportChatProvider.notifier).load(),
            ),
            _ => Column(
              children: [
                Expanded(
                  child: chat.messages.isEmpty
                      ? _Empty(hours: config?.workingHours ?? '')
                      : _Messages(chat: chat),
                ),
                if (off)
                  _OffBanner(phone: config?.callCenterPhone ?? '')
                else ...[
                  if (chat.isClosed) _Note(text: l10n.supportChatClosedNote),
                  if (chat.sendFailure != null)
                    _Note(
                      key: const Key('support-send-error'),
                      text: _sendError(l10n, chat.sendFailure!),
                      error: true,
                    ),
                  _Composer(
                    controller: _text,
                    maxLength: config?.maxLength ?? 2000,
                    onSend: _send,
                  ),
                ],
              ],
            ),
          },
        ),
      ),
    );
  }

  static String _sendError(AppLocalizations l10n, SupportFailure failure) =>
      switch (failure.kind) {
        SupportFailureKind.rateLimited => l10n.supportChatRateLimited,
        SupportFailureKind.invalidText => l10n.supportChatInvalidText,
        SupportFailureKind.unauthorized ||
        SupportFailureKind.forbidden => l10n.supportChatSessionError,
        SupportFailureKind.disabled => l10n.supportChatOffNote,
        _ => l10n.supportChatSendError,
      };
}

class _Messages extends ConsumerWidget {
  const _Messages({required this.chat});
  final SupportChatState chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = chat.messages;
    return ListView.builder(
      key: const Key('support-messages'),
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      itemCount: messages.length + (chat.hasOlder ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Text(
                context.l10n.supportChatOlder,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ),
          );
        }
        final messageIndex = messages.length - 1 - index;
        final message = messages[messageIndex];

        final showDate =
            messageIndex == 0 ||
            !DateUtils.isSameDay(
              message.at.toLocal(),
              messages[messageIndex - 1].at.toLocal(),
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showDate)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.subtleSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      (message.at.toLocal().year == DateTime.now().year
                              ? DateFormat.MMMMd(
                                  Localizations.localeOf(context)
                                      .toLanguageTag(),
                                )
                              : DateFormat.yMMMMd(
                                  Localizations.localeOf(context)
                                      .toLanguageTag(),
                                ))
                          .format(message.at.toLocal()),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ),
            _Bubble(
              message: message,
              onRetry: message.clientId == null
                  ? null
                  : () => ref
                        .read(supportChatProvider.notifier)
                        .retry(message.clientId!),
            ),
          ],
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onRetry});
  final SupportMessage message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final key = Key('support-msg-${message.idEnc ?? message.clientId}');
    if (message.sender == SupportSender.system) {
      return Padding(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Text(
            '${l10n.supportChatAutoReply}: ${message.text}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      );
    }
    final mine = message.isMine;
    final failed = message.delivery == SupportDelivery.failed;
    final sending = message.delivery == SupportDelivery.sending;
    return Align(
      key: key,
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (!mine)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.support_agent_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.supportChatSupportLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Opacity(
                opacity: sending ? 0.6 : 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: mine
                        ? AppColors.primaryContainer
                        : AppColors.glassSurface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(mine ? 20 : 6),
                      bottomRight: Radius.circular(mine ? 6 : 20),
                    ),
                  ),
                  child: SelectableText(
                    message.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.text,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                child: failed
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.supportChatFailed,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                          TextButton(
                            key: const Key('support-retry'),
                            onPressed: onRetry,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 28),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            child: Text(context.l10n.retry),
                          ),
                        ],
                      )
                    : Text(
                        sending ? l10n.supportChatSending : _time(message.at),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Local message time in HH:mm format.
  static String _time(DateTime at) {
    final local = at.toLocal();

    String two(int value) => value.toString().padLeft(2, '0');

    return '${two(local.hour)}:${two(local.minute)}';
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.hours});
  final String hours;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 44,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.supportChatEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (hours.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.supportHubHours(hours),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.failure, required this.onRetry});
  final SupportFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session =
        failure?.kind == SupportFailureKind.unauthorized ||
        failure?.kind == SupportFailureKind.forbidden;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              session
                  ? l10n.supportChatSessionError
                  : l10n.supportChatLoadFailed,
              key: const Key('support-load-failed'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (!session)
              FilledButton(
                key: const Key('support-load-retry'),
                onPressed: onRetry,
                child: Text(l10n.retry),
              ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: error ? AppColors.error : AppColors.textMuted),
    ),
  );
}

class _OffBanner extends StatelessWidget {
  const _OffBanner({required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: StudentGlassCard(
        child: ListTile(
          key: const Key('support-off'),
          leading: const Icon(Icons.phone_outlined, color: AppColors.primary),
          title: Text(l10n.supportChatOffNote),
          subtitle: phone.isEmpty ? null : Text(phone),
          onTap: phone.isEmpty
              ? null
              : () => launchUrl(
                  Uri(
                    scheme: 'tel',
                    path: phone.replaceAll(RegExp(r'[^\d+]'), ''),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.maxLength,
    required this.onSend,
  });
  final TextEditingController controller;
  final int maxLength;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canSend = controller.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const Key('support-composer'),
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: maxLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: l10n.supportChatHint,
                counterText: '',
                filled: true,
                fillColor: AppColors.glassSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('support-send'),
            tooltip: l10n.supportChatSend,
            onPressed: canSend ? onSend : null,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.disabledSurface,
              disabledForegroundColor: AppColors.textDisabled,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.send_rounded, size: 22),
          ),
        ],
      ),
    );
  }
}
