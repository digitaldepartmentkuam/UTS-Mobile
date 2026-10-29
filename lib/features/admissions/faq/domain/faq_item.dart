enum FaqCategory { admission, documents, testing, tuition }

class FaqItem {
  final String id;
  final FaqCategory category;
  final String question;
  final String answer;

  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
  });
}
