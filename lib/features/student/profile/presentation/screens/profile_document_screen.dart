part of '../profile_detail_screens.dart';

class ProfileDocumentScreen extends StatelessWidget {
  const ProfileDocumentScreen({super.key});

  @override
  Widget build(BuildContext context) => _CardScaffold(
    title: context.l10n.studentUiIdentityDocument,
    builder: (context, ref, card) {
      final d = card.document;
      final names = _Names.of(context, ref);
      final editable = card.can.editPersonal && card.personalDataAvailable;
      final l10n = context.l10n;
      return [
        StudentGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderRow(
                  icon: Icons.badge_outlined,
                  title: l10n.studentUiDocument,
                  card: card,
                ),
                if (!card.personalDataAvailable) ...[
                  const SizedBox(height: 12),
                  _Notice(l10n.studentUiDocumentUnavailable),
                ],
                if (card.can.writeNote) ...[
                  const SizedBox(height: 12),
                  _EditButton(
                    label: l10n.studentUiReportError,
                    icon: Icons.flag_outlined,
                    onPressed: () => _showReportDialog(context),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _ContactsGroup(
          title: l10n.studentUiIdentityDocument,
          rows: [
            _personalChoiceRow(
              context,
              ref,
              enabled: editable,
              icon: Icons.badge_outlined,
              title: l10n.studentUiDocumentKind,
              shown: labelOf(documentKindLabels(l10n), d.kind),
              current: d.kind,
              options: documentKindLabels(l10n),
              editKey: const Key('document-field-kind'),
              fieldKey: CardField.kind,
              save: (ref, change) =>
                  _saveDocumentChange(context.l10n, ref, change),
              highlightEmpty: true,
            ),
            if (d.hasNumber)
              _RevealRow(
                key: ObjectKey(d),
                icon: Icons.pin_outlined,
                label: l10n.studentUiDocumentNumber,
                masked: d.numberMasked,
                editKey: const Key('document-field-number'),
                onReveal: card.personalDataAvailable && card.can.revealIds
                    ? _revealer(ref, 'documentNumber')
                    : null,
                onEdit: editable
                    ? () => _showDocumentNumberDialog(context, ref, d)
                    : null,
              )
            else
              _ContactRow(
                icon: Icons.pin_outlined,
                label: l10n.studentUiDocumentNumber,
                value: null,
                emptyLabel: l10n.studentUiNotSpecifiedMasculine,
                highlightEmpty: true,
                editKey: const Key('document-field-number'),
                onEdit: editable
                    ? () => _showDocumentNumberDialog(context, ref, d)
                    : null,
              ),
            _documentTextRow(
              context,
              ref,
              enabled: editable,
              title: l10n.studentUiSeries,
              value: d.series,
              fieldKey: CardField.series,
              editKey: const Key('document-field-series'),
            ),
            _documentDateRow(
              context,
              ref,
              enabled: editable,
              title: l10n.studentUiIssueDate,
              value: d.issuedOn,
              fieldKey: CardField.issuedOn,
              editKey: const Key('document-field-issued'),
              lastDate: DateTime.now(),
            ),
            _documentDateRow(
              context,
              ref,
              enabled: editable,
              title: l10n.studentUiValidUntil,
              value: d.validUntil,
              fieldKey: CardField.validUntil,
              editKey: const Key('document-field-until'),
              lastDate: DateTime(2200),
            ),
            _personalListRow(
              context,
              ref,
              enabled: editable,
              icon: Icons.account_balance_outlined,
              title: l10n.studentUiIssuer,
              shown: names.text('doc_issuer', d.issuer),
              current: d.issuer,
              kind: 'doc_issuer',
              fieldKey: CardField.issuer,
              editKey: const Key('document-field-issuer'),
              save: (ref, change) =>
                  _saveDocumentChange(context.l10n, ref, change),
            ),
            _documentTextRow(
              context,
              ref,
              enabled: editable,
              title: l10n.studentUiOtherIssuer,
              value: d.issuerText,
              fieldKey: CardField.issuerText,
              editKey: const Key('document-field-issuer-text'),
              capitalization: TextCapitalization.sentences,
            ),
          ],
        ),
      ];
    },
  );
}

/// Контакты студента. Каждое поле открывается своим окном: сервер всё равно
/// принимает часть целиком, поэтому при сохранении уходит вся часть, а меняется одно поле.
