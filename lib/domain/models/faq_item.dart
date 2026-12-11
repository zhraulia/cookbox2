/// Model domain butir Pertanyaan yang Sering Diajukan (FAQ).
/// Pure Dart tanpa ketergantungan Flutter Material (`iconName` & `colorHex`
/// dipetakan menjadi `IconData` dan `Color` di lapisan UI).
class FaqItem {
  const FaqItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    this.iconName = 'help_outline_rounded',
    this.colorHex = '#FF9800',
  });

  final String id;
  final String question;
  final String answer;
  final String category;
  final String iconName;
  final String colorHex;
}
