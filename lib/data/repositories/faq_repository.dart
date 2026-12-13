import 'dart:math';

import '../services/support_api_service.dart';
import '../../domain/models/faq_item.dart';
import '../../domain/models/support_report.dart';

/// Repository Single Source of Truth untuk data FAQ dan laporan pengaduan.
/// Pure Dart tanpa mengimpor `flutter/material.dart`.
class FaqRepository {
  factory FaqRepository({
    SupportApiService? apiService,
    List<SupportReport>? initialReports,
  }) => FaqRepository._(apiService, initialReports);

  FaqRepository._(this._apiService, List<SupportReport>? initialReports)
    : _faqs = List<FaqItem>.from(_defaultFaqs),
      _reports = List<SupportReport>.from(initialReports ?? _defaultReports);

  static const List<FaqItem> _defaultFaqs = [
    FaqItem(
      id: 'faq_1',
      question: 'Bagaimana cara pesan paket bahan masak?',
      answer: 'Pilih menu dari UMKM mitra favorit di katalog harian, pilih porsi, lalu tentukan jam antar instan atau jadwal pengiriman esok pagi.',
      category: '📦 Pesanan & Bayar',
      iconName: 'shopping_bag_outlined',
      colorHex: '#FF9800',
    ),
    FaqItem(
      id: 'faq_2',
      question: 'Metode pembayaran apa saja yang didukung?',
      answer: 'Kami menerima pembayaran melalui Transfer Bank, QRIS, E-Wallet (OVO, GoPay, Dana), dan bayar di tempat (COD).',
      category: '📦 Pesanan & Bayar',
      iconName: 'payment',
      colorHex: '#2196F3',
    ),
    FaqItem(
      id: 'faq_3',
      question: 'Apakah bahan makanan dijamin segar dan higienis?',
      answer: 'Ya, semua bahan disortir ketat, dicuci bersih, dan dikemas secara higienis sebelum dikirim ke lokasi Anda.',
      category: '🥬 Kualitas Bahan',
      iconName: 'verified_user_outlined',
      colorHex: '#4CAF50',
    ),
    FaqItem(
      id: 'faq_4',
      question: 'Berapa lama bahan masak tahan disimpan?',
      answer: 'Sebaiknya dimasak pada hari yang sama. Jika disimpan di kulkas (chiller), tahan hingga 2-3 hari untuk sayuran, dan di freezer untuk ayam/daging.',
      category: '🥬 Kualitas Bahan',
      iconName: 'ac_unit',
      colorHex: '#03A9F4',
    ),
  ];

  static const List<SupportReport> _defaultReports = [
    SupportReport(
      id: '#LP-2041',
      category: 'Pesanan & Pengiriman Bahan',
      title: 'Sayur kurang lengkap',
      description: 'Paket Sayur Asem Segar - Pesanan #CB-882910',
      status: '⏳ Sedang Diproses',
    ),
  ];

  final SupportApiService? _apiService;
  final List<FaqItem> _faqs;
  final List<SupportReport> _reports;

  bool get isApiBacked => _apiService != null;

  /// Mengambil seluruh daftar FAQ.
  List<FaqItem> getFaqs() => List.unmodifiable(_faqs);

  /// Mengambil daftar FAQ berdasarkan kategori tertentu.
  List<FaqItem> getFaqsByCategory(String category) {
    if (category == 'Semua Topik') {
      return getFaqs();
    }
    return _faqs.where((faq) => faq.category == category).toList();
  }

  /// Mengambil daftar riwayat laporan pelanggan.
  List<SupportReport> getReports() => List.unmodifiable(_reports);

  /// Mengambil FAQ dari API dan memperbarui cache repository.
  Future<List<FaqItem>> fetchFaqs({String? category, String? query}) async {
    final apiService = _apiService;
    if (apiService == null) {
      final normalizedCategory = category?.trim();
      final normalizedQuery = query?.trim().toLowerCase() ?? '';
      return _faqs.where((faq) {
        final matchesCategory =
            normalizedCategory == null ||
            normalizedCategory.isEmpty ||
            faq.category == normalizedCategory;
        final matchesQuery =
            normalizedQuery.isEmpty ||
            faq.question.toLowerCase().contains(normalizedQuery) ||
            faq.answer.toLowerCase().contains(normalizedQuery);
        return matchesCategory && matchesQuery;
      }).toList();
    }

    final faqs = await apiService.fetchFaqs(category: category, query: query);
    final isInitialRequest =
        (category == null || category.trim().isEmpty) &&
        (query == null || query.trim().isEmpty);
    final resolvedFaqs = faqs.isEmpty && isInitialRequest ? _defaultFaqs : faqs;
    _faqs
      ..clear()
      ..addAll(resolvedFaqs);
    return List.unmodifiable(_faqs);
  }

  /// Mengambil laporan pengguna dari API dan memperbarui cache repository.
  Future<List<SupportReport>> fetchReports({String? status}) async {
    final apiService = _apiService;
    if (apiService == null) return getReports();

    final reports = await apiService.fetchReports(status: status);
    _reports
      ..clear()
      ..addAll(reports);
    return getReports();
  }

  /// Mengirim laporan melalui API, atau mempertahankan simulasi untuk repository lokal.
  Future<SupportReport> submitReport({
    required String category,
    required String title,
    required String description,
    SupportReportPhotoUpload? photo,
  }) async {
    final apiService = _apiService;
    if (apiService != null) {
      final report = await apiService.createReport(
        category: category,
        title: title.trim(),
        description: description.trim(),
        photo: photo,
      );
      _reports.removeWhere((existing) => existing.id == report.id);
      _reports.insert(0, report);
      return report;
    }

    await Future<void>.delayed(const Duration(seconds: 2));
    final randomId = Random().nextInt(9000) + 1000;
    final report = SupportReport(
      id: '#LP-$randomId',
      category: category,
      title: title.trim(),
      description: description.trim(),
      status: '⏳ Sedang Diproses',
    );
    _reports.insert(0, report);
    return report;
  }
}
