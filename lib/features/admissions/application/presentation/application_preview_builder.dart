import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/admissions/application/domain/application_preview_data.dart';

/// UI-independent representation of the localized application document.
class ApplicationPreviewDocument {
  const ApplicationPreviewDocument({
    required this.recipientLines,
    required this.applicantLines,
    required this.title,
    required this.bodyParagraphs,
    required this.detailLines,
    required this.formattedDate,
    required this.signatureLabel,
    required this.plainText,
    required this.requiresContinuation,
  });

  final List<String> recipientLines;
  final List<String> applicantLines;
  final String title;
  final List<String> bodyParagraphs;
  final List<String> detailLines;
  final String formattedDate;
  final String signatureLabel;
  final String plainText;
  final bool requiresContinuation;
}

class ApplicationPreviewBuilder {
  const ApplicationPreviewBuilder._();

  static ApplicationPreviewDocument buildDocument(
    ApplicationPreviewData data,
    AppLocalizations l10n,
  ) {
    final formattedDate = formatDate(data.applicationDate);
    final recipientLines = <String>[
      l10n.applicationPreviewRecipient(data.university),
      data.rectorFullName,
    ];
    final applicantLines = <String>[
      l10n.applicationPreviewApplicant(data.fullName),
      l10n.applicationPreviewAddress(data.address),
      l10n.applicationPreviewPhone(data.phone),
      if (data.email.trim().isNotEmpty)
        l10n.applicationPreviewEmail(data.email),
    ];
    final bodyParagraphs = <String>[
      l10n.applicationPreviewBody(data.university),
    ];
    final detailLines = <String>[
      l10n.applicationPreviewEducationLine(data.educationLevel),
      l10n.applicationPreviewProgramLine(data.programCode, data.programName),
      l10n.applicationPreviewStudyModeLine(data.studyMode),
      l10n.applicationPreviewFundingLine(data.fundingType),
    ];
    final sections = <String>[
      ...recipientLines,
      '',
      ...applicantLines,
      '',
      l10n.applicationPreviewDocumentTitle,
      '',
      ...bodyParagraphs,
      '',
      ...detailLines,
      '',
      l10n.applicationPreviewDateLine(formattedDate),
      l10n.applicationPreviewSignature,
    ];
    final values = <String>[
      data.university,
      data.rectorFullName,
      data.fullName,
      data.address,
      data.phone,
      data.email,
      data.programName,
      data.programCode,
    ];

    return ApplicationPreviewDocument(
      recipientLines: List.unmodifiable(recipientLines),
      applicantLines: List.unmodifiable(applicantLines),
      title: l10n.applicationPreviewDocumentTitle,
      bodyParagraphs: List.unmodifiable(bodyParagraphs),
      detailLines: List.unmodifiable(detailLines),
      formattedDate: formattedDate,
      signatureLabel: l10n.applicationPreviewSignature,
      plainText: sections.join('\n'),
      requiresContinuation:
          values.any((value) => value.length > 90) ||
          values.fold<int>(0, (sum, value) => sum + value.length) > 520,
    );
  }

  static String build(ApplicationPreviewData data, AppLocalizations l10n) =>
      buildDocument(data, l10n).plainText;

  static String formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';
}
