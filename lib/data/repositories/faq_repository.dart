import 'dart:math';

import '../../domain/models/faq_item.dart';
import '../../domain/models/support_report.dart';

/// Repository Single Source of Truth untuk data FAQ dan laporan pengaduan.
/// Pure Dart tanpa mengimpor `flutter/material.dart`.
class FaqRepository {
  FaqRepository({List<SupportReport>? initialReports})
    : _reports = List<SupportReport>.from(
        initialReports ?? _defaultReports,
      );

  static const List<FaqItem> _faqs = [
    FaqItem(
      id: 'faq_1',
      question: 'Bagaimana cara pesan paket bahan masak?',
      answer:
          'Pilih menu dari UMKM mitra favorit di katalog harian, pilih porsi, lalu tentukan jam antar instan atau jadwal pengiriman esok pagi.',
      category: '📦 Pesanan & Bayar',
      iconName: 'shopping_bag_outlined',
      colorHex: '#FF9800',
    ),
    FaqItem(
      id: 'faq_2',
      question: 'Metode pembayaran apa saja yang didukung?',
      answer:
          'Kami menerima pembayaran melalui Transfer Bank, QRIS, E-Wallet (OVO, GoPay, Dana), dan bayar di tempat (COD).',
      category: '📦 Pesanan & Bayar',
      iconName: 'payment',
      colorHex: '#2196F3',
    ),
    FaqItem(
      id: 'faq_3',
      question: 'Apakah bahan makanan dijamin segar dan higienis?',
      answer:
          'Ya, semua bahan disortir ketat, dicuci bersih, dan dikemas secara higienis sebelum dikirim ke lokasi Anda.',
      category: '🥬 Kualitas Bahan',
      iconName: 'verified_user_outlined',
      colorHex: '#4CAF50',
    ),
    FaqItem(
      id: 'faq_4',
      question: 'Berapa lama bahan masak tahan disimpan?',
      answer:
          'Sebaiknya dimasak pada hari yang sama. Jika disimpan di kulkas (chiller), tahan hingga 2-3 hari untuk sayuran, dan di freezer untuk ayam/daging.',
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

  final List<SupportReport> _reports;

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

  /// Menambahkan laporan baru ke daftar riwayat (simulasi asinkron).
  Future<SupportReport> submitReport({
    required String category,
    required String title,
    required String description,
  }) async {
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
