import 'package:flutter/foundation.dart';

import '../../../data/repositories/order_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/command.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';

/// ViewModel untuk layar form ulasan pesanan (`ReviewScreen`).
class ReviewViewModel extends ChangeNotifier {
  ReviewViewModel({
    required this.order,
    required this._orderRepository,
  }) : _rating = order.review?.rating ?? 0,
       _existingPhotoUrl = order.review?.photoUrl {
    submitReviewCommand = Command1<Review, String>(_submitReview);
  }

  /// Batas maksimum ukuran foto ulasan (5 MB), selaras dengan backend.
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  final Order order;
  final OrderRepository _orderRepository;
  late final Command1<Review, String> submitReviewCommand;

  int _rating;
  String? _ratingError;
  String? _errorMessage;
  String? _photoError;
  ReviewPhotoUpload? _pickedPhoto;
  final String? _existingPhotoUrl;
  bool _removeExistingPhoto = false;

  bool get isEditMode => order.review != null;
  int get rating => _rating;
  String? get ratingError => _ratingError;
  String? get errorMessage => _errorMessage;
  String? get photoError => _photoError;
  ReviewPhotoUpload? get pickedPhoto => _pickedPhoto;

  /// URL foto lama dari server yang masih aktif (belum diganti atau dihapus).
  String? get activeExistingPhotoUrl =>
      (_pickedPhoto == null && !_removeExistingPhoto)
      ? _existingPhotoUrl
      : null;

  bool get hasPhoto => _pickedPhoto != null || activeExistingPhotoUrl != null;
  bool get isLoading => submitReviewCommand.running;

  String get ratingLabel {
    switch (_rating) {
      case 1:
        return 'Sangat Buruk';
      case 2:
        return 'Buruk';
      case 3:
        return 'Cukup';
      case 4:
        return 'Bagus';
      case 5:
        return 'Sangat Puas!';
      default:
        return 'Pilih bintang untuk menilai';
    }
  }

  void setRating(int value) {
    _rating = value;
    _ratingError = null;
    notifyListeners();
  }

  bool validateRating() {
    _ratingError = Validators.rating(_rating);
    notifyListeners();
    return _ratingError == null;
  }

  /// Menyimpan foto ulasan yang dipilih dari kamera/galeri setelah cek ukuran.
  void setPickedPhoto(ReviewPhotoUpload photo) {
    if (photo.bytes.isEmpty) {
      _photoError = 'File foto yang dipilih kosong.';
      notifyListeners();
      return;
    }
    if (photo.bytes.length > maxPhotoBytes) {
      _photoError = 'Ukuran foto ulasan maksimal 5 MB.';
      notifyListeners();
      return;
    }
    _pickedPhoto = photo;
    _removeExistingPhoto = false;
    _photoError = null;
    notifyListeners();
  }

  /// Menghapus foto yang dipilih atau menandai foto lama untuk dihapus saat simpan.
  void removePhoto() {
    _pickedPhoto = null;
    _removeExistingPhoto = _existingPhotoUrl != null;
    _photoError = null;
    notifyListeners();
  }

  void setPhotoError(String? message) {
    _photoError = message;
    notifyListeners();
  }

  Future<Result<Review>> _submitReview(String rawComment) async {
    _errorMessage = null;
    notifyListeners();
    try {
      final trimmedComment = rawComment.trim();
      final Review review;
      if (isEditMode) {
        review = await _orderRepository.updateReview(
          orderCode: order.id,
          rating: _rating,
          comment: trimmedComment,
          photo: _pickedPhoto,
          removePhoto: _pickedPhoto == null && _removeExistingPhoto,
        );
      } else {
        review = await _orderRepository.createReview(
          orderCode: order.id,
          rating: _rating,
          comment: trimmedComment,
          photo: _pickedPhoto,
        );
      }
      return Result.ok(review);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return Result.error(e);
    } catch (e) {
      _errorMessage = errorMessageOf(e);
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    submitReviewCommand.dispose();
    super.dispose();
  }
}
