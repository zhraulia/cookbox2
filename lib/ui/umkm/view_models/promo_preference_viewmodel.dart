import 'package:flutter/foundation.dart';

import '../../../domain/models/promo_preference.dart';
import '../../../domain/models/umkm.dart';
import '../../../utils/command.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';

/// ViewModel untuk layar form Preferensi Promo (`PromoPreferenceScreen`).
class PromoPreferenceViewModel extends ChangeNotifier {
  PromoPreferenceViewModel({
    required this.umkm,
    this.simulateError = false,
  }) {
    final current = umkm.promo;
    if (current != null) {
      _selectedTypes.addAll(current.types);
    }
    submitCommand = Command1<PromoPreference, String>(_submit);
  }

  final Umkm umkm;
  final bool simulateError;

  late final Command1<PromoPreference, String> submitCommand;

  final List<String> _selectedTypes = [];
  String? _typeError;
  String? _errorMessage;

  bool get isEditing => umkm.isFollowing;
  bool get isSubmitting => submitCommand.running;
  List<String> get selectedTypes => List.unmodifiable(_selectedTypes);
  bool get hasDiscountSelected =>
      _selectedTypes.contains(PromoPreference.discount);
  String? get typeError => _typeError;
  String? get errorMessage => _errorMessage;

  String get initialDiscountText =>
      umkm.promo?.minDiscount?.toString() ?? '';

  void toggleType(String type, bool selected) {
    if (selected) {
      if (!_selectedTypes.contains(type)) {
        _selectedTypes.add(type);
      }
    } else {
      _selectedTypes.remove(type);
    }
    _typeError = null;
    notifyListeners();
  }

  bool validateTypes() {
    _typeError = Validators.atLeastOne(
      _selectedTypes,
      message: 'Pilih minimal 1 jenis promo',
    );
    notifyListeners();
    return _typeError == null;
  }

  Future<Result<PromoPreference>> _submit(String rawDiscountText) async {
    _errorMessage = null;
    notifyListeners();
    try {
      final preference = PromoPreference(
        types: List<String>.of(_selectedTypes),
        minDiscount: hasDiscountSelected
            ? int.parse(rawDiscountText.trim())
            : null,
      );

      await Future<void>.delayed(const Duration(seconds: 1));
      if (simulateError) {
        throw Exception('Gagal menyimpan pilihan promo. Coba lagi.');
      }
      return Result.ok(preference);
    } catch (e) {
      _errorMessage = errorMessageOf(e);
      notifyListeners();
      return Result.error(Exception(_errorMessage));
    }
  }

  @override
  void dispose() {
    submitCommand.dispose();
    super.dispose();
  }
}
