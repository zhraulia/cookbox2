import 'package:flutter/foundation.dart';

import '../../../data/repositories/promo_repository.dart';
import '../../../data/repositories/umkm_repository.dart';
import '../../../domain/models/umkm_promo.dart';
import '../../../utils/command.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';

/// ViewModel untuk lembar notifikasi promo dalam aplikasi (`PromoNotificationSheet`).
class PromoNotificationViewModel extends ChangeNotifier {
  PromoNotificationViewModel({
    required this._umkmRepository,
    required this._promoRepository,
  }) {
    loadPromosCommand = Command0<List<PromoMatch>>(_loadPromos);
  }

  final UmkmRepository _umkmRepository;
  final PromoRepository _promoRepository;

  late final Command0<List<PromoMatch>> loadPromosCommand;

  List<PromoMatch> _matches = [];
  String _errorMessage = '';
  bool _hasLoadedOnce = false;

  bool get isLoading =>
      loadPromosCommand.running || (!_hasLoadedOnce && _errorMessage.isEmpty);
  bool get hasError => _errorMessage.isNotEmpty && !loadPromosCommand.running;
  String get errorMessage => _errorMessage;

  List<PromoMatch> get inbox => _promoRepository.inboxFrom(_matches);

  bool isRead(String promoId) => _promoRepository.isRead(promoId);

  void markAsRead(String promoId) {
    _promoRepository.markAsRead(promoId);
    notifyListeners();
  }

  void dismiss(String promoId) {
    _promoRepository.dismiss(promoId);
    notifyListeners();
  }

  Future<Result<List<PromoMatch>>> _loadPromos() async {
    _errorMessage = '';
    notifyListeners();
    try {
      final umkmList = await _umkmRepository.fetchUmkm();
      final promos = await _promoRepository.fetchPromos();
      _matches = _promoRepository.findMatching(umkmList, promos);
      _hasLoadedOnce = true;
      return Result.ok(_matches);
    } catch (e) {
      debugPrint('Gagal memuat notifikasi promo: $e');
      _errorMessage = errorMessageOf(e);
      _hasLoadedOnce = true;
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    loadPromosCommand.dispose();
    super.dispose();
  }
}
