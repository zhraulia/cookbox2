import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/cart_item.dart';
import '../../../domain/models/delivery_location.dart';
import '../../../routing/app_routes.dart';
import '../../../utils/error_message.dart';
import '../../../utils/formatters.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/cart_checkout_viewmodel.dart';
import '../view_models/cart_viewmodel.dart';
import '../view_models/order_status_viewmodel.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key, required this.merchantName});

  final String merchantName;

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  static const _paymentOptions = [
    (
      name: 'QRIS/Saldo Digital',
      description: 'Gopay, OVO, ShopeePay, DANA',
      icon: Icons.qr_code_2_rounded,
    ),
    (
      name: 'Transfer Bank Virtual Account',
      description: 'BCA, Mandiri, BRI, BNI',
      icon: Icons.account_balance_outlined,
    ),
    (
      name: 'Tunai Saat Terima/COD',
      description: 'Bayar langsung saat pesanan diterima',
      icon: Icons.payments_outlined,
    ),
  ];

  Future<void> _openLocationPicker() async {
    final checkoutVm = context.read<CartCheckoutViewModel>();
    final result = await Navigator.pushNamed<DeliveryLocation>(
      context,
      AppRoutes.locationPicker,
      arguments: checkoutVm.deliveryLocation,
    );

    if (!mounted) return;
    if (result != null) {
      checkoutVm.setDeliveryLocation(result);
    }
  }

  Future<void> _confirmOrder(CartViewModel cartVm) async {
    final checkoutVm = context.read<CartCheckoutViewModel>();
    final validationError = checkoutVm.validateBeforeSubmit();
    if (validationError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(validationError)));
      return;
    }

    final items = cartVm.itemsFor(widget.merchantName);
    await checkoutVm.submitOrderCommand.execute(items);
    if (!mounted) return;

    final result = checkoutVm.submitOrderCommand.result;
    if (result is Ok<CheckoutOutcome>) {
      final outcome = result.value;
      String? cartWarning;
      try {
        await cartVm.clearMerchant(widget.merchantName);
      } on Exception catch (error) {
        cartWarning =
            'Keranjang belum berhasil diperbarui: ${errorMessageOf(error)}';
      }
      if (!mounted) return;

      final warnings = [
        outcome.paymentWarning,
        cartWarning,
      ].whereType<String>().toList();
      if (warnings.isNotEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(warnings.join(' '))));
      }
      context.read<OrderStatusViewModel>().addServerOrder(outcome.order);
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.orderConfirmation,
        arguments: outcome.order,
      );
    } else if (result is Error<CheckoutOutcome>) {
      final msg = result.error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartVm = context.watch<CartViewModel>();
    final checkoutVm = context.watch<CartCheckoutViewModel>();
    final merchantItems = cartVm.itemsFor(widget.merchantName);
    final isCartEmpty = merchantItems.isEmpty;
    final deliveryFee = checkoutVm.deliveryFee;
    final subtotal = cartVm.subtotalFor(widget.merchantName);
    final total = checkoutVm.calculateTotal(subtotal);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          'Checkout ${widget.merchantName}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: isCartEmpty
          ? EmptyView(
              message:
                  'Tidak ada item dari ${widget.merchantName} di keranjang',
              icon: Icons.shopping_cart_outlined,
            )
          : IgnorePointer(
              ignoring: checkoutVm.isSubmitting,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  _CartItemsSection(
                    items: merchantItems,
                    onRemove: (itemId) => _runCartAction(
                      () => context.read<CartViewModel>().removeItem(itemId),
                    ),
                    onDecrease: (itemId) => _runCartAction(
                      () => context.read<CartViewModel>().decreaseQuantity(
                        itemId,
                      ),
                    ),
                    onIncrease: (itemId) => _runCartAction(
                      () => context.read<CartViewModel>().increaseQuantity(
                        itemId,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  _DeliveryMethodSection(
                    selectedMethod: checkoutVm.deliveryMethod,
                    onMethodChanged: checkoutVm.setDeliveryMethod,
                    addressText:
                        checkoutVm.deliveryLocation?.address ??
                        'Belum ada lokasi, ketuk Ubah Alamat',
                    onChangeAddress: _openLocationPicker,
                    merchantName: widget.merchantName,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  _PaymentMethodSection(
                    paymentOptions: _paymentOptions,
                    selectedPayment: checkoutVm.selectedPayment,
                    onSelectPayment: checkoutVm.setSelectedPayment,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  _PaymentSummarySection(
                    subtotal: subtotal,
                    deliveryFee: deliveryFee,
                    total: total,
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
              ),
            ),
      bottomNavigationBar: isCartEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.field,
                AppSpacing.page,
                AppSpacing.page,
              ),
              child: FilledButton(
                onPressed: checkoutVm.isSubmitting
                    ? null
                    : () => _confirmOrder(cartVm),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                  ),
                ),
                child: checkoutVm.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : Text(
                        'Konfirmasi Pesanan (${AppFormatters.rupiah(total)})',
                      ),
              ),
            ),
    );
  }

  Future<void> _runCartAction(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessageOf(error))));
    }
  }
}

// ==========================================
// SECTIONS & COMPONENTS
// ==========================================

/// Section daftar item di keranjang beserta kontrol jumlah dan tombol hapus.
class _CartItemsSection extends StatelessWidget {
  const _CartItemsSection({
    required this.items,
    required this.onRemove,
    required this.onDecrease,
    required this.onIncrease,
  });

  final List<CartItem> items;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onDecrease;
  final ValueChanged<String> onIncrease;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(title: 'Rincian Paket Masak (${items.length} Menu)'),
        const SizedBox(height: AppSpacing.field),
        for (final cartItem in items)
          CartItemCard(
            cartItem: cartItem,
            onRemove: () => onRemove(cartItem.item.id),
            onDecrease: () => onDecrease(cartItem.item.id),
            onIncrease: () => onIncrease(cartItem.item.id),
          ),
      ],
    );
  }
}

/// Section pilihan pengantaran (Diantar / Ambil Sendiri) dan kartu alamat/pickup.
class _DeliveryMethodSection extends StatelessWidget {
  const _DeliveryMethodSection({
    required this.selectedMethod,
    required this.onMethodChanged,
    required this.addressText,
    required this.onChangeAddress,
    required this.merchantName,
  });

  final String selectedMethod;
  final ValueChanged<String> onMethodChanged;
  final String addressText;
  final VoidCallback onChangeAddress;
  final String merchantName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'Pilihan Pengantaran'),
        const SizedBox(height: AppSpacing.field),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: CartCheckoutViewModel.deliveryOption,
              label: Text('Diantar'),
              icon: Icon(Icons.delivery_dining_outlined),
            ),
            ButtonSegment(
              value: CartCheckoutViewModel.pickupOption,
              label: Text('Ambil Sendiri'),
              icon: Icon(Icons.storefront_outlined),
            ),
          ],
          selected: {selectedMethod},
          onSelectionChanged: (selection) => onMethodChanged(selection.first),
        ),
        const SizedBox(height: AppSpacing.field),
        if (selectedMethod == CartCheckoutViewModel.deliveryOption)
          _AddressCard(
            addressText: addressText,
            onChangeAddress: onChangeAddress,
          )
        else
          _PickupCard(merchantName: merchantName),
      ],
    );
  }
}

/// Section pilihan metode pembayaran menggunakan kartu reusable.
class _PaymentMethodSection extends StatelessWidget {
  const _PaymentMethodSection({
    required this.paymentOptions,
    required this.selectedPayment,
    required this.onSelectPayment,
  });

  final List<({String name, String description, IconData icon})> paymentOptions;
  final String? selectedPayment;
  final ValueChanged<String> onSelectPayment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'Metode Pembayaran'),
        const SizedBox(height: AppSpacing.field),
        for (final option in paymentOptions)
          _PaymentOptionCard(
            icon: option.icon,
            title: option.name,
            subtitle: option.description,
            isSelected: selectedPayment == option.name,
            onTap: () => onSelectPayment(option.name),
          ),
      ],
    );
  }
}

/// Section ringkasan rincian pembayaran (subtotal, ongkir, total).
class _PaymentSummarySection extends StatelessWidget {
  const _PaymentSummarySection({
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
  });

  final int subtotal;
  final int deliveryFee;
  final int total;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Pembayaran',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.section),
          _SummaryRow(
            label: 'Subtotal Paket',
            value: AppFormatters.rupiah(subtotal),
          ),
          const SizedBox(height: AppSpacing.field),
          _SummaryRow(
            label: 'Ongkos Kirim',
            value: AppFormatters.rupiah(deliveryFee),
          ),
          const Divider(height: AppSpacing.section),
          _SummaryRow(
            label: 'Total Pembayaran',
            value: AppFormatters.rupiah(total),
            isTotal: true,
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.headlineSmall);
  }
}

class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.cartItem,
    required this.onRemove,
    required this.onDecrease,
    required this.onIncrease,
  });

  final CartItem cartItem;
  final VoidCallback onRemove;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final item = cartItem.item;
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: AppSpacing.field),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.field),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.compactRadius),
              child: SizedBox(
                width: 76,
                height: 76,
                child: item.imageUrl == null
                    ? const _CartImageFallback()
                    : Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const _CartImageFallback(),
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.field),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus ${item.title}',
                        visualDensity: VisualDensity.compact,
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    item.merchantName,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.priceLabel} / porsi',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      _QuantityControl(
                        quantity: cartItem.quantity,
                        stock: item.stock,
                        onDecrease: onDecrease,
                        onIncrease: onIncrease,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.quantity,
    required this.stock,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int quantity;
  final int? stock;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Kurangi jumlah',
            visualDensity: VisualDensity.compact,
            onPressed: onDecrease,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Text('$quantity', style: Theme.of(context).textTheme.bodyLarge),
          IconButton(
            tooltip: 'Tambah jumlah',
            visualDensity: VisualDensity.compact,
            onPressed: stock != null && quantity >= stock! ? null : onIncrease,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.addressText,
    required this.onChangeAddress,
  });

  final String addressText;
  final VoidCallback onChangeAddress;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.primary),
          const SizedBox(width: AppSpacing.field),
          Expanded(child: Text(addressText)),
          TextButton(
            onPressed: onChangeAddress,
            child: const Text('Ubah Alamat'),
          ),
        ],
      ),
    );
  }
}

class _PickupCard extends StatelessWidget {
  const _PickupCard({required this.merchantName});

  final String merchantName;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.storefront_outlined, color: AppColors.primary),
          const SizedBox(width: AppSpacing.field),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchantName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.small),
                Text(
                  'Jam operasional: 08.00–20.00',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  const _PaymentOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: AppSpacing.field),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: AppSpacing.field),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected ? AppColors.primary : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final style = isTotal
        ? Theme.of(context).textTheme.headlineSmall
        : Theme.of(context).textTheme.bodyLarge;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: child,
      ),
    );
  }
}

class _CartImageFallback extends StatelessWidget {
  const _CartImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.infoBackground,
      child: Center(
        child: Icon(Icons.restaurant_outlined, color: AppColors.primary),
      ),
    );
  }
}
