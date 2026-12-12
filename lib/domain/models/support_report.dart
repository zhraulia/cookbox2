/// Model domain laporan pengaduan pelanggan.
class SupportReport {
  const SupportReport({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.status,
    this.adminReply,
    this.repliedAt,
    this.createdAt,
  });

  final String id;
  final String category;
  final String title;
  final String description;
  final String status;
  final String? adminReply;
  final DateTime? repliedAt;
  final DateTime? createdAt;
}
