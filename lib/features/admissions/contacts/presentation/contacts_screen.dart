import '../../../../l10n/localization_extensions.dart';
import '../../../../shared/widgets/student_glass_card.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/floating_glass_dock.dart';
import 'package:flutter_application_1/shared/widgets/app_state_view.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../programs/presentation/admissions_error.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/contacts/application/campus_contacts_provider.dart';
import 'package:flutter_application_1/features/admissions/contacts/data/campus_contacts.dart';

class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  static const _blue = AppColors.primary;

  Future<void> _openUrl(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw StateError('launchUrl returned false');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.contactsOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(campusContactsProvider);
    return Scaffold(
      appBar: UniversalAppBar(title: Text(context.l10n.contactsTitle)),
      body: SafeArea(
        bottom: false,
        child: contacts.when(
          loading: () => const AppStateView.loading(compact: false),
          error: (_, _) => AppStateView(
            compact: false,
            icon: Icons.cloud_off_outlined,
            tone: AppStateTone.error,
            title: applicantServerError(context),
            actionLabel: context.l10n.retry,
            onAction: () => ref.invalidate(campusContactsProvider),
          ),
          data: (data) => _content(context, data),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CampusContacts data) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            FloatingGlassDock.clearance(context),
          ),
          children: [
            if (data.callCenter != null) ...[
              _callCenter(context, data.callCenter!),
              const SizedBox(height: 24),
            ],
            Text(
              context.l10n.contactsPlacesTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final place in data.places) _place(context, place),
            if (data.phones.isNotEmpty) ...[
              const SizedBox(height: 16),
              _phones(context, data.phones),
            ],
          ],
        ),
      ),
    );
  }

  Widget _callCenter(BuildContext context, CampusCallCenter callCenter) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.support_agent, color: Colors.white, size: 36),
          const SizedBox(height: 12),
          Text(
            callCenter.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            callCenter.phone,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () =>
                _openUrl(context, Uri(scheme: 'tel', path: callCenter.dial)),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _blue,
            ),
            icon: const Icon(Icons.phone),
            label: Text(context.l10n.contactsCall),
          ),
        ],
      ),
    );
  }

  Widget _place(BuildContext context, CampusPlace place) {
    return StudentGlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.apartment_outlined, color: _blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    place.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(place.address),
            if (place.description != null && place.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                place.description!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openUrl(
                  context,
                  Uri.https('www.google.com', '/maps/search/', {
                    'api': '1',
                    'query': place.mapQuery,
                  }),
                ),
                icon: const Icon(Icons.map_outlined),
                label: Text(context.l10n.contactsOpenMap),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _phones(BuildContext context, List<String> phones) {
    return StudentGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.contactsPhonesTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final phone in phones) Text(phone),
          ],
        ),
      ),
    );
  }
}
