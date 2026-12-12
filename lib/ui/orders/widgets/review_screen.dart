import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../domain/models/review.dart';
import '../../../routing/app_routes.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/review_viewmodel.dart';

/// Fungsi pemilih foto ulasan (opsional diinjeksi saat widget test).
typedef ReviewPhotoPicker =
    Future<ReviewPhotoUpload?> Function(ImageSource source);

/// Halaman form untuk memberikan atau memperbarui ulasan pesanan beserta foto opsional.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, this.onPickPhoto});

  /// Override pemilih foto untuk pengujian tanpa platform channel `image_picker`.
  final ReviewPhotoPicker? onPickPhoto;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();
  final _imagePicker = ImagePicker();
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    final existing = context.read<ReviewViewModel>().order.review;
    if (existing != null) {
      _reviewController.text = existing.comment;
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final viewModel = context.read<ReviewViewModel>();
    if (_isPickingPhoto || viewModel.isLoading) return;

    setState(() => _isPickingPhoto = true);
    viewModel.setPhotoError(null);

    try {
      final ReviewPhotoUpload? selected;
      if (widget.onPickPhoto != null) {
        selected = await widget.onPickPhoto!(source);
      } else {
        final picked = await _imagePicker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (picked == null) {
          selected = null;
        } else {
          final bytes = await picked.readAsBytes();
          final name = picked.name.trim().isNotEmpty
              ? picked.name.trim()
              : 'review_photo.jpg';
          selected = ReviewPhotoUpload(bytes: bytes, fileName: name);
        }
      }

      if (!mounted || selected == null) return;
      viewModel.setPickedPhoto(selected);
    } catch (_) {
      if (!mounted) return;
      viewModel.setPhotoError(
        'Gagal mengambil foto. Pastikan izin kamera/galeri tersedia.',
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  Future<void> _submitReview() async {
    FocusScope.of(context).unfocus();

    final viewModel = context.read<ReviewViewModel>();
    final ratingValid = viewModel.validateRating();
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!ratingValid || !formValid) return;

    final isEditMode = viewModel.isEditMode;
    await viewModel.submitReviewCommand.execute(_reviewController.text);
    if (!mounted) return;

    final result = viewModel.submitReviewCommand.result;
    if (result is Ok<Review>) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditMode ? 'Ulasan berhasil diperbarui!' : 'Ulasan terkirim!',
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.pop(context, result.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReviewViewModel>();
    final order = viewModel.order;
    final firstCartItem = order.items.isNotEmpty ? order.items.first : null;
    final item = firstCartItem?.item;

    return PopScope(
      canPop: !viewModel.isLoading,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
            onPressed: viewModel.isLoading
                ? null
                : () => Navigator.maybePop(context),
          ),
          title: Text(
            viewModel.isEditMode ? 'Ubah Ulasan' : 'Beri Ulasan',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.page),
              child: GestureDetector(
                onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                child: const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primaryDark,
                  child: Icon(Icons.person, size: 18, color: AppColors.surface),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item != null)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.radius),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.compactRadius,
                            ),
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: item.imageUrl != null
                                  ? Image.network(
                                      item.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                                color: AppColors.border,
                                                child: const Icon(
                                                  Icons.restaurant,
                                                  color: AppColors.muted,
                                                ),
                                              ),
                                    )
                                  : Container(
                                      color: AppColors.border,
                                      child: const Icon(
                                        Icons.restaurant,
                                        color: AppColors.muted,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.field),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.storefront_outlined,
                                      size: 13,
                                      color: AppColors.muted,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        item.merchantName,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${firstCartItem?.quantity ?? 1} porsi',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.fieldVertical),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                      vertical: AppSpacing.section,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Bagaimana pesananmu?',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.section),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final starIndex = index + 1;
                            final isSelected = starIndex <= viewModel.rating;
                            return IconButton(
                              key: ValueKey('review-star-$starIndex'),
                              iconSize: 38,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                isSelected
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: isSelected
                                    ? AppColors.star
                                    : AppColors.starInactive,
                              ),
                              onPressed: viewModel.isLoading
                                  ? null
                                  : () => viewModel.setRating(starIndex),
                            );
                          }),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          viewModel.ratingLabel,
                          style: TextStyle(
                            color: viewModel.rating > 0
                                ? AppColors.ink
                                : AppColors.muted,
                            fontSize: 12,
                            fontWeight: viewModel.rating > 0
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        if (viewModel.ratingError != null) ...[
                          const SizedBox(height: AppSpacing.small),
                          Text(
                            viewModel.ratingError!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.fieldVertical),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ceritakan pengalamanmu',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.field),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.fieldFill,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.compactRadius,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _reviewController,
                                minLines: 3,
                                maxLines: 5,
                                maxLength: 500,
                                onChanged: (_) => setState(() {}),
                                validator: Validators.reviewComment,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 13,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText:
                                      'Tulis ulasanmu di sini (opsional, maksimal 500 karakter)',
                                  hintStyle: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                  counterText: '',
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: Text(
                                  '${_reviewController.text.length}/500',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.fieldVertical),
                  _buildPhotoSection(viewModel),
                  if (viewModel.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.field),
                    ErrorBanner(message: viewModel.errorMessage!),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.page),
          child: AppButton(
            label: viewModel.isEditMode ? 'Simpan Perubahan' : 'Kirim Ulasan',
            isLoading: viewModel.isLoading,
            onPressed: _submitReview,
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(ReviewViewModel viewModel) {
    final pickedPhoto = viewModel.pickedPhoto;
    final existingPhotoUrl = ApiConfig.resolveMediaUrl(
      viewModel.activeExistingPhotoUrl,
    );
    final isBusy = viewModel.isLoading || _isPickingPhoto;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.page),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.photo_camera_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              SizedBox(width: 6),
              Text(
                'Tambahkan Foto',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Unggah foto bahan atau hasil masakanmu (JPG/PNG/WEBP, maks. 5 MB).',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: AppSpacing.field),
          if (pickedPhoto != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.compactRadius),
              child: Image.memory(
                pickedPhoto.bytes,
                key: const ValueKey('review-picked-photo'),
                width: double.infinity,
                height: 176,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 176,
                  color: AppColors.fieldFill,
                  alignment: Alignment.center,
                  child: const Text(
                    'Pratinjau foto tidak tersedia',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              pickedPhoto.fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ] else if (existingPhotoUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.compactRadius),
              child: Image.network(
                existingPhotoUrl,
                key: const ValueKey('review-existing-photo'),
                width: double.infinity,
                height: 176,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 176,
                  color: AppColors.fieldFill,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.muted,
                    size: 32,
                  ),
                ),
              ),
            ),
          ],
          if (viewModel.hasPhoto) const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('pick-photo-gallery'),
                icon: const Icon(Icons.photo_library_outlined, size: 17),
                label: Text(viewModel.hasPhoto ? 'Ganti Galeri' : 'Galeri'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.compactRadius,
                    ),
                  ),
                ),
                onPressed: isBusy
                    ? null
                    : () => _pickPhoto(ImageSource.gallery),
              ),
              OutlinedButton.icon(
                key: const ValueKey('pick-photo-camera'),
                icon: const Icon(Icons.camera_alt_outlined, size: 17),
                label: Text(viewModel.hasPhoto ? 'Ganti Kamera' : 'Kamera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.compactRadius,
                    ),
                  ),
                ),
                onPressed: isBusy ? null : () => _pickPhoto(ImageSource.camera),
              ),
              if (viewModel.hasPhoto)
                TextButton.icon(
                  key: const ValueKey('remove-review-photo'),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Hapus Foto'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: isBusy ? null : viewModel.removePhoto,
                ),
            ],
          ),
          if (viewModel.photoError != null) ...[
            const SizedBox(height: AppSpacing.small),
            Text(
              viewModel.photoError!,
              style: const TextStyle(color: AppColors.error, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
