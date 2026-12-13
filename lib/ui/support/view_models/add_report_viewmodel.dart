import 'package:flutter/foundation.dart';

import '../../../data/repositories/faq_repository.dart';
import '../../../domain/models/support_report.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Input pengiriman laporan pengaduan pelanggan.
typedef SubmitReportParams = ({String title, String description});

/// ViewModel untuk layar Buat Pengaduan (`AddReportScreen`).
class AddReportViewModel extends ChangeNotifier {
  AddReportViewModel({
    required this._faqRepository,
    required String initialCategory,
  }) : _selectedCategory = categories.contains(initialCategory)
           ? initialCategory
           : categories.first {
    submitReportCommand = Command1<SupportReport, SubmitReportParams>(
      _submitReport,
    );
  }

  static const List<String> categories = [
    'Pesanan & Pengiriman Bahan',
    'Pembayaran',
    'Akun',
    'Lainnya',
  ];

  static const int maxPhotoBytes = 5 * 1024 * 1024;

  final FaqRepository _faqRepository;

  late final Command1<SupportReport, SubmitReportParams> submitReportCommand;

  String _selectedCategory;
  SupportReportPhotoUpload? _pickedPhoto;
  String? _photoError;

  String get selectedCategory => _selectedCategory;
  bool get isLoading => submitReportCommand.running;
  SupportReportPhotoUpload? get pickedPhoto => _pickedPhoto;
  String? get photoError => _photoError;

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  /// Menyimpan foto bukti yang dipilih setelah memeriksa ukuran file.
  void setPickedPhoto(SupportReportPhotoUpload photo) {
    if (photo.bytes.isEmpty) {
      _photoError = 'File foto bukti yang dipilih kosong.';
    } else if (photo.bytes.length > maxPhotoBytes) {
      _photoError = 'Ukuran foto bukti maksimal 5 MB.';
    } else {
      _pickedPhoto = photo;
      _photoError = null;
    }
    notifyListeners();
  }

  void removePhoto() {
    _pickedPhoto = null;
    _photoError = null;
    notifyListeners();
  }

  void setPhotoError(String? message) {
    _photoError = message;
    notifyListeners();
  }

  Future<Result<SupportReport>> _submitReport(
    SubmitReportParams params,
  ) async {
    try {
      final created = await _faqRepository.submitReport(
        category: _selectedCategory,
        title: params.title,
        description: params.description,
        photo: _pickedPhoto,
      );
      return Result.ok(created);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  @override
  void dispose() {
    submitReportCommand.dispose();
    super.dispose();
  }
}
