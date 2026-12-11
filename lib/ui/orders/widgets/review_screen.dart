import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/review.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/review_viewmodel.dart';

/// Halaman form untuk memberikan atau memperbarui ulasan pesanan.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();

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

  Future<void> _submitReview() async {
    FocusScope.of(context).unfocus();

    final viewModel = context.read<ReviewViewModel>();
    final ratingValid = viewModel.validateRating();
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!ratingValid || !formValid) return;

    await viewModel.submitReviewCommand.execute(_reviewController.text);
    if (!mounted) return;

    final result = viewModel.submitReviewCommand.result;
    if (result is Ok<Review>) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ulasan terkirim!'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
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
          title: const Text(
            'Beri Ulasan',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.more_vert, color: AppColors.ink),
              onPressed: () {},
            ),
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.page),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryDark,
                child: Icon(Icons.person, size: 18, color: AppColors.surface),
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
                                maxLength: 200,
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
                                      'Tulis ulasanmu di sini (minimal 10 karakter)',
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
                                  '${_reviewController.text.length}/200',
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
            label: 'Kirim Ulasan',
            isLoading: viewModel.isLoading,
            onPressed: _submitReview,
          ),
        ),
      ),
    );
  }
}
