import 'package:material_ui/material_ui.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/push_gateway.dart';

void showIncomingPushBanner(
  BuildContext context,
  PushMessage message,
  VoidCallback onOpen,
) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      key: const Key('incoming-push-banner'),
      duration: Duration(seconds: message.urgent ? 10 : 6),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.title.isNotEmpty)
            Text(
              message.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          if (message.body.isNotEmpty)
            Text(message.body, maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
      ),
      action: SnackBarAction(
        label: context.l10n.notificationsOpen,
        onPressed: onOpen,
      ),
    ),
  );
}
