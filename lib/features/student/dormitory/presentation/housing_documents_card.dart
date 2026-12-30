import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/student/dormitory/application/student_housing_providers.dart';
import 'package:flutter_application_1/features/student/dormitory/domain/housing_documents.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/shared/widgets/student_glass_card.dart';

enum HousingItem { identity, benefit, medical, receipt }

/// Sending a document, one at a time: the next step of the application and the list of
/// documents both start it.
mixin HousingUploads<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  /// What is being sent now.
  HousingItem? sending;

  String _failure(AppLocalizations t, HousingUploadFailureKind kind) {
    return switch (kind) {
      HousingUploadFailureKind.network => t.housingUploadNoConnection,
      HousingUploadFailureKind.unauthorized => t.housingSessionExpired,
      HousingUploadFailureKind.tooLarge => t.housingUploadTooLarge,
      HousingUploadFailureKind.wrongType => t.housingUploadWrongType,
      HousingUploadFailureKind.tooMany => t.housingLimitFilesReachedRemoveExtra,
      HousingUploadFailureKind.locked =>
        t.housingDocumentAlreadyCheckedOnlyOffice,
      HousingUploadFailureKind.tooOften => t.housingTooManyAttemptsWaitLittle,
      HousingUploadFailureKind.unavailable => t.housingCouldNotUploadFileTry,
    };
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<T?> _choose<T>(
    String title,
    List<(T value, IconData? icon, String label)> options, {
    String? hint,
  }) => showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  hint,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            for (final (index, (value, icon, label)) in options.indexed)
              ListTile(
                key: Key('housing-option-$index'),
                leading: icon == null
                    ? null
                    : Icon(icon, color: AppColors.primary),
                title: Text(label),
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    ),
  );

  /// Asks which file and from where, sends it and reloads the application.
  Future<void> addDocument(HousingItem item, AppLocalizations t) async {
    if (sending != null) return;
    final repository = ref.read(housingDocumentsRepositoryProvider);
    try {
      HousingFileSlot? slot;
      String? benefit;
      switch (item) {
        case HousingItem.identity:
          slot = HousingFileSlot.identity;
        case HousingItem.receipt:
          slot = HousingFileSlot.receipt;
        case HousingItem.medical:
          slot = await _choose(t.housingWhichCertificate, [
            (HousingFileSlot.medical075, null, t.housingForm075),
            (HousingFileSlot.medical063, null, t.housingForm063Vaccinations),
            (HousingFileSlot.fluorography, null, t.housingChestXRay),
          ]);
        case HousingItem.benefit:
          setState(() => sending = item);
          final list = await repository.benefits();
          if (!mounted) return;
          setState(() => sending = null);
          final language = Localizations.localeOf(context).languageCode;
          benefit = await _choose(t.housingWhichBenefit, [
            for (final b in list)
              (
                b.code,
                null,
                switch (language) {
                  'kk' => b.nameKk ?? b.nameRu,
                  'en' => b.nameEn ?? b.nameRu,
                  _ => b.nameRu,
                },
              ),
          ]);
          if (benefit != null) slot = HousingFileSlot.benefit;
      }
      if (slot == null || !mounted) return;
      final source = await _choose(t.housingWhereFile, [
        (
          HousingFileSource.camera,
          Icons.photo_camera_outlined,
          t.housingTakePhoto,
        ),
        (
          HousingFileSource.gallery,
          Icons.photo_library_outlined,
          t.housingChoosePhoto,
        ),
        (HousingFileSource.file, Icons.attach_file, t.housingChooseFilePdf),
      ], hint: t.housingUploadHint);
      if (source == null) return;
      final file = await ref.read(housingFilePickerProvider).pick(source);
      if (file == null || !mounted) return;
      setState(() => sending = item);
      await repository.upload(slot, file, benefitCode: benefit);
      if (!mounted) return;
      _say(t.housingDocumentUploaded);
      await ref.read(myHousingProvider.notifier).reload();
    } on HousingUploadFailure catch (failure) {
      if (mounted) _say(_failure(t, failure.kind));
    } catch (_) {
      // The camera or the gallery is not allowed, or the file cannot be read.
      if (mounted) {
        _say(t.housingCouldNotOpenFileCheck);
      }
    } finally {
      if (mounted) setState(() => sending = null);
    }
  }
}

/// What a [HousingFoldHeader] folds: its height changes smoothly.
class HousingFoldBody extends StatelessWidget {
  const HousingFoldBody({
    required this.open,
    required this.builder,
    this.onEnd,
    super.key,
  });

  final bool open;
  final WidgetBuilder builder;
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    final child = open
        ? builder(context)
        : const SizedBox(width: double.infinity);
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      onEnd: onEnd,
      child: child,
    );
  }
}

/// The row that folds and unfolds a part of the screen.
class HousingFoldHeader extends StatelessWidget {
  const HousingFoldHeader({
    required this.icon,
    required this.title,
    required this.open,
    required this.onTap,
    this.trailing,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? trailing;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: open,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: 8),
              Text(
                trailing,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(
                Icons.expand_more,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// «Документы»: what goes with the application and what is needed before check-in.
class HousingDocumentsCard extends StatefulWidget {
  const HousingDocumentsCard({
    required this.documents,
    required this.t,
    required this.sending,
    required this.onAdd,
    super.key,
  });

  final HousingDocuments documents;
  final AppLocalizations t;
  final HousingItem? sending;
  final ValueChanged<HousingItem> onAdd;

  @override
  State<HousingDocumentsCard> createState() => _HousingDocumentsCardState();
}

class _HousingDocumentsCardState extends State<HousingDocumentsCard> {
  bool _open = false;

  Widget _row(HousingItem item, String title, HousingDocumentState? state) {
    final t = widget.t;
    final (color, icon, label) = switch (state) {
      HousingDocumentState.checked => (
        AppColors.success,
        Icons.check_circle,
        t.housingDocumentChecked,
      ),
      HousingDocumentState.uploaded => (
        AppColors.warningText,
        Icons.schedule,
        t.housingBeingChecked,
      ),
      HousingDocumentState.missing => (
        AppColors.textSecondary,
        Icons.radio_button_unchecked,
        t.housingNotUploaded,
      ),
      null => (
        AppColors.textSecondary,
        Icons.radio_button_unchecked,
        t.housingOptionalOnlyIfHaveOne,
      ),
    };
    final missing = state == null || state == HousingDocumentState.missing;
    return Padding(
      key: Key('housing-document-${item.name}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(label, style: TextStyle(color: color, fontSize: 12)),
              ],
            ),
          ),
          if (widget.sending == item)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          // A checked document is the office's; another benefit may still be added.
          else if (state != HousingDocumentState.checked ||
              item == HousingItem.benefit)
            TextButton(
              key: Key('housing-upload-${item.name}'),
              onPressed: widget.sending == null
                  ? () => widget.onAdd(item)
                  : null,
              child: Text(
                missing
                    ? t.housingUpload
                    : item == HousingItem.receipt
                    ? t.housingReplace
                    : t.housingAdd,
              ),
            ),
        ],
      ),
    );
  }

  Widget _step(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 2),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final documents = widget.documents;
    // The benefit is optional, so it is not counted.
    final needed = [documents.identity, documents.medical, documents.receipt];
    final ready = needed.where((d) => d != HousingDocumentState.missing).length;
    return StudentGlassCard(
      key: const Key('housing-documents'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HousingFoldHeader(
            key: const Key('housing-documents-toggle'),
            icon: Icons.folder_outlined,
            title: t.housingDocuments,
            trailing: t.housingReadyCount(ready, needed.length),
            open: _open,
            onTap: () => setState(() => _open = !_open),
          ),
          HousingFoldBody(
            open: _open,
            builder: (context) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _step(t.housingWithApplication),
                  _row(
                    HousingItem.identity,
                    t.housingIdentityDocument,
                    documents.identity,
                  ),
                  _row(
                    HousingItem.benefit,
                    t.housingSocialStatusBenefit,
                    documents.benefit,
                  ),
                  _step(t.housingBeforeCheckIn),
                  _row(
                    HousingItem.medical,
                    t.housingMedicalCertificate,
                    documents.medical,
                  ),
                  _row(
                    HousingItem.receipt,
                    t.housingReceipt,
                    documents.receipt,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.housingDocumentsAreTakenFromCard,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
