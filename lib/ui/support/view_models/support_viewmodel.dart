import 'package:flutter/foundation.dart';

import '../../../data/repositories/faq_repository.dart';
import '../../../domain/models/faq_item.dart';
import '../../../domain/models/support_report.dart';

/// ViewModel untuk layar Pusat Bantuan (`SupportScreen`).
class SupportViewModel extends ChangeNotifier {
  SupportViewModel({required this._faqRepository});

  static const List<String> topics = [
    'Semua Topik',
    '📦 Pesanan & Bayar',
    '🥬 Kualitas Bahan',
  ];

  final FaqRepository _faqRepository;

  String _selectedTopic = 'Semua Topik';
  bool _showAllFaq = false;

  String get selectedTopic => _selectedTopic;
  bool get showAllFaq => _showAllFaq;

  List<FaqItem> get displayedFaqs {
    final filtered = _selectedTopic == 'Semua Topik'
        ? _faqRepository.getFaqs()
        : _faqRepository.getFaqsByCategory(_selectedTopic);
    if (!_showAllFaq && filtered.length > 3) {
      return filtered.take(3).toList();
    }
    return filtered;
  }

  List<SupportReport> get reportHistory => _faqRepository.getReports();

  void selectTopic(String topic) {
    if (_selectedTopic == topic) return;
    _selectedTopic = topic;
    _showAllFaq = false;
    notifyListeners();
  }

  void toggleShowAllFaq() {
    _showAllFaq = !_showAllFaq;
    notifyListeners();
  }

  void refreshReports() {
    notifyListeners();
  }
}
