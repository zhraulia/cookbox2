import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';

/// Widget reusable untuk menampilkan foto ulasan dari server beserta dialog
/// pratinjau ukuran penuh saat ditekan.
class ReviewPhotoPreview extends StatelessWidget {
  const ReviewPhotoPreview({
    super.key,
    required this.photoUrl,
    this.height = 168,
  });

  final String photoUrl;
  final double height;

  void _openFullScreenPreview(BuildContext context, String resolvedUrl) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Center(
                child: Image.network(
                  resolvedUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 40,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Foto ulasan tidak dapat dimuat.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConfig.resolveMediaUrl(photoUrl);
    if (resolvedUrl == null) return const SizedBox.shrink();

    return GestureDetector(
      key: const ValueKey('review-photo-preview'),
      onTap: () => _openFullScreenPreview(context, resolvedUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.compactRadius),
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppSpacing.compactRadius),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.muted,
                        size: 28,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Foto ulasan tidak dapat dimuat',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.zoom_in_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Perbesar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
