import 'package:flutter/foundation.dart';

import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/command.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';

/// ViewModel untuk layar form ulasan pesanan (`ReviewScreen`).
class ReviewViewModel extends ChangeNotifier {
  ReviewViewModel({required this.order})
    : _rating = order.review?.rating ?? 0 {
    submitReviewCommand = Command1<Review, String>(_submitReview);
  }

  final Order order;
  late final Command1<Review, String> submitReviewCommand;

  int _rating;
  String? _ratingError;
  String? _errorMessage;

  int get rating => _rating;
  String? get ratingError => _ratingError;
  String? get errorMessage => _errorMessage;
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

  Future<Result<Review>> _submitReview(String rawComment) async {
    _errorMessage = null;
    notifyListeners();
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final review = Review(
        id: order.review?.id ?? 'REV-${DateTime.now().millisecondsSinceEpoch}',
        rating: _rating,
        comment: rawComment.trim(),
        createdAt: DateTime.now(),
      );
      return Result.ok(review);
    } catch (e) {
      _errorMessage = errorMessageOf(e);
      notifyListeners();
      return Result.error(Exception(_errorMessage));
    }
  }

  @override
  void dispose() {
    submitReviewCommand.dispose();
    super.dispose();
  }
}
