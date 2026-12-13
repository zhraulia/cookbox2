import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/faq_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/faq_item.dart';
import '../../../domain/models/support_report.dart';

/// ViewModel untuk layar Pusat Bantuan (`SupportScreen`).
class SupportViewModel extends ChangeNotifier {
  SupportViewModel({required this._faqRepository})
    : _faqs = _faqRepository.getFaqs(),
      _reportHistory = _faqRepository.getReports();

  static const List<String> topics = [
    'Semua Topik',
    '📦 Pesanan & Bayar',
    '🥬 Kualitas Bahan',
  ];

  final FaqRepository _faqRepository;

  String _selectedTopic = 'Semua Topik';
  String _searchQuery = '';
  bool _showAllFaq = false;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  List<FaqItem> _faqs;
  List<SupportReport> _reportHistory;

  String get selectedTopic => _selectedTopic;
  String get searchQuery => _searchQuery;
  bool get showAllFaq => _showAllFaq;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  List<FaqItem> get displayedFaqs {
    if (!_showAllFaq && _faqs.length > 3) {
      return _faqs.take(3).toList();
    }
    return List.unmodifiable(_faqs);
  }

  List<SupportReport> get reportHistory => List.unmodifiable(_reportHistory);

  void selectTopic(String topic) {
    if (_selectedTopic == topic) return;
    _selectedTopic = topic;
    _showAllFaq = false;
    notifyListeners();
    unawaited(loadData());
  }

  void toggleShowAllFaq() {
    _showAllFaq = !_showAllFaq;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
  }

  Future<void> searchFaqs(String query) async {
    _searchQuery = query.trim();
    await loadData();
  }

  /// Memuat FAQ dan riwayat laporan dari API untuk tampilan bantuan.
  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final category = _selectedTopic == 'Semua Topik' ? null : _selectedTopic;
      final faqFuture = _faqRepository.fetchFaqs(
        category: category,
        query: _searchQuery,
      );
      final faqs = await faqFuture;
      final reports = await _faqRepository.fetchReports();
      _faqs = faqs;
      _reportHistory = reports;
      _hasLoaded = true;
    } on ApiException catch (error) {
      // FAQ lokal tetap ditampilkan jika endpoint belum berisi data atau
      // sedang tidak tersedia, supaya halaman Bantuan tidak menjadi kosong.
      _faqs = _faqRepository.getFaqs();
      _reportHistory = _faqRepository.getReports();
      _hasLoaded = true;
      _errorMessage = error.message;
    } catch (_) {
      _faqs = _faqRepository.getFaqs();
      _reportHistory = _faqRepository.getReports();
      _hasLoaded = true;
      _errorMessage = 'Data pusat bantuan belum dapat dimuat. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menyegarkan riwayat laporan setelah laporan baru dikirim.
  Future<void> refreshReports() async {
    _reportHistory = _faqRepository.getReports();
    notifyListeners();
    if (!_faqRepository.isApiBacked) return;

    try {
      _reportHistory = await _faqRepository.fetchReports();
      _errorMessage = null;
      _hasLoaded = true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Riwayat laporan belum dapat dimuat. Coba lagi.';
    } finally {
      notifyListeners();
    }
  }
}
