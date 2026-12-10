import 'package:flutter/material.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/application/application/application_providers.dart';

import 'application_details_screen.dart';

class ApplicationAccessScreen extends ConsumerStatefulWidget {
  const ApplicationAccessScreen({super.key});
  @override
  ConsumerState<ApplicationAccessScreen> createState() =>
      _ApplicationAccessScreenState();
}

class _ApplicationAccessScreenState
    extends ConsumerState<ApplicationAccessScreen> {
  final _number = TextEditingController();
  final _code = TextEditingController();
  bool _loading = false;
  String? _error;
  @override
  void dispose() {
    _number.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: UniversalAppBar(title: Text(l10n.applicationCheck)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.applicationMemoryWarning),
                const SizedBox(height: 16),
                TextField(
                  controller: _number,
                  decoration: InputDecoration(
                    labelText: l10n.applicationNumber,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _code,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.applicationAccessCode,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _access,
                  child: Text(l10n.applicationCheck),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _access() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(applicationRepositoryProvider)
        .access(_number.text, _code.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result == null) {
      setState(() => _error = l10n.applicationAccessDenied);
      return;
    }
    ref.read(recentApplicationsProvider.notifier).grant(result);
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ApplicationDetailsScreen(application: result),
      ),
    );
  }
}
