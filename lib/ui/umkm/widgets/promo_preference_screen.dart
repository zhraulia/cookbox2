import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/promo_preference.dart';
import '../../../domain/models/umkm.dart';
import '../../../utils/result.dart';
import '../../../utils/validators.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/promo_preference_viewmodel.dart';

const double _iconSize = 16;

/// Layar form pilihan promo saat mengikuti / mengubah preferensi promo UMKM.
class PromoPreferenceScreen extends StatefulWidget {
  const PromoPreferenceScreen({super.key});

  @override
  State<PromoPreferenceScreen> createState() => _PromoPreferenceScreenState();
}

class _PromoPreferenceScreenState extends State<PromoPreferenceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _discountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _discountController.text = context
        .read<PromoPreferenceViewModel>()
        .initialDiscountText;
  }

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final viewModel = context.read<PromoPreferenceViewModel>();
    final typesValid = viewModel.validateTypes();
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!typesValid || !formValid) return;

    await viewModel.submitCommand.execute(_discountController.text);
    if (!mounted) return;

    final result = viewModel.submitCommand.result;
    if (result is Ok<PromoPreference>) {
      Navigator.pop(context, result.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PromoPreferenceViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          viewModel.isEditing ? 'Ubah Pilihan Promo' : 'Ikuti UMKM',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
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
                _UmkmSummaryCard(umkm: viewModel.umkm),
                const SizedBox(height: AppSpacing.section),
                Text('Jenis promo', style: textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.small),
                Text(
                  'Pilih satu atau lebih promo yang ingin kamu terima.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.field),
                Wrap(
                  spacing: AppSpacing.small,
                  children: [
                    for (final type in PromoPreference.availableTypes)
                      FilterChip(
                        label: Text(type),
                        selected: viewModel.selectedTypes.contains(type),
                        onSelected: viewModel.isSubmitting
                            ? null
                            : (selected) =>
                                  viewModel.toggleType(type, selected),
                        selectedColor: AppColors.infoAccent,
                        checkmarkColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                      ),
                  ],
                ),
                if (viewModel.typeError != null) ...[
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    viewModel.typeError!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
                if (viewModel.hasDiscountSelected) ...[
                  const SizedBox(height: AppSpacing.section),
                  AppTextField(
                    controller: _discountController,
                    label: 'Minimal diskon (%)',
                    hint: 'Contoh: 20',
                    keyboardType: TextInputType.number,
                    validator: (value) => Validators.numberInRange(
                      value,
                      PromoPreference.minDiscountLimit,
                      PromoPreference.maxDiscountLimit,
                      fieldName: 'Minimal diskon',
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.section),
                Text(
                  viewModel.selectedTypes.isEmpty
                      ? 'Belum ada promo dipilih'
                      : 'Kamu akan menerima: ${viewModel.selectedTypes.join(', ')}',
                  style: textTheme.bodyLarge,
                ),
                if (viewModel.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.field),
                  ErrorBanner(message: viewModel.errorMessage!),
                ],
                const SizedBox(height: AppSpacing.section),
                AppButton(
                  label: viewModel.isEditing
                      ? 'Simpan Perubahan'
                      : 'Simpan dan Ikuti',
                  isLoading: viewModel.isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UmkmSummaryCard extends StatelessWidget {
  const _UmkmSummaryCard({required this.umkm});

  final Umkm umkm;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          Text(umkm.name, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.small),
          Row(
            children: [
              const Icon(Icons.star, size: _iconSize, color: AppColors.accent),
              const SizedBox(width: AppSpacing.small),
              Text(umkm.rating.toStringAsFixed(1), style: textTheme.bodyLarge),
              const SizedBox(width: AppSpacing.field),
              Expanded(
                child: Text(
                  umkm.category,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
