import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/delivery_location.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/location_picker_viewmodel.dart';

/// Screen untuk memilih lokasi pengantaran menggunakan OpenStreetMap & [LocationPickerViewModel].
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLocation());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final viewModel = context.read<LocationPickerViewModel>();
    await viewModel.initLocationCommand.execute();
    if (!mounted) return;
    final warning = viewModel.gpsFallbackWarning;
    if (warning != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(warning)));
    }
  }

  Future<void> _moveToCurrentLocation() async {
    final viewModel = context.read<LocationPickerViewModel>();
    await viewModel.moveToCurrentLocationCommand.execute();
    if (!mounted) return;

    final result = viewModel.moveToCurrentLocationCommand.result;
    if (result is Ok<LatLng>) {
      _mapController.move(result.value, 16.0);
    } else if (result is Error<LatLng>) {
      final msg = result.error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  void _onSelectSearchResult(DeliveryLocation location) {
    FocusScope.of(context).unfocus();
    final target = context.read<LocationPickerViewModel>().selectSearchResult(
      location,
    );
    _searchController.text = location.address;
    _mapController.move(target, 16.0);
  }

  void _confirmSelection() {
    final selected = context
        .read<LocationPickerViewModel>()
        .buildSelectedLocation();
    Navigator.pop(context, selected);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LocationPickerViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Lokasi Pengantaran'),
        backgroundColor: AppColors.surface,
      ),
      body: viewModel.isLoadingInitialLocation
          ? const Center(child: LoadingView(message: 'Menyiapkan peta...'))
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: viewModel.currentCenter,
                    initialZoom: 16.0,
                    onPositionChanged: (camera, hasGesture) {
                      viewModel.updateCenter(
                        camera.center,
                        triggerReverseGeocode: hasGesture,
                      );
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.cookbox',
                    ),
                  ],
                ),

                // 2. Pin lokasi tetap di tengah layar (ujung pin berada tepat di tengah)
                Center(
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 38),
                      child: Icon(
                        Icons.location_pin,
                        size: 46,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),

                // 3. Kotak Pencarian di bagian atas
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radius),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: viewModel.onSearchChanged,
                            decoration: InputDecoration(
                              hintText: 'Cari alamat atau nama tempat...',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.primary,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        viewModel.onSearchChanged('');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.page,
                                vertical: AppSpacing.fieldVertical,
                              ),
                            ),
                          ),
                        ),

                        // Daftar Hasil Pencarian
                        if (viewModel.showSearchResults)
                          Card(
                            elevation: 4,
                            margin: const EdgeInsets.only(top: 4),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radius),
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 220),
                              child: viewModel.isSearching
                                  ? const Padding(
                                      padding: EdgeInsets.all(AppSpacing.page),
                                      child: Center(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    )
                                  : viewModel.searchResults.isEmpty
                                      ? const Padding(
                                          padding:
                                              EdgeInsets.all(AppSpacing.page),
                                          child: EmptyView(
                                            message: 'Tempat tidak ditemukan',
                                            icon: Icons.search_off_rounded,
                                          ),
                                        )
                                      : ListView.separated(
                                          shrinkWrap: true,
                                          padding: EdgeInsets.zero,
                                          itemCount:
                                              viewModel.searchResults.length,
                                          separatorBuilder: (_, _) =>
                                              const Divider(height: 1),
                                          itemBuilder: (context, index) {
                                            final item =
                                                viewModel.searchResults[index];
                                            return ListTile(
                                              dense: true,
                                              leading: const Icon(
                                                Icons.location_on_outlined,
                                                color: AppColors.primary,
                                              ),
                                              title: Text(
                                                item.address,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyLarge,
                                              ),
                                              onTap: () =>
                                                  _onSelectSearchResult(item),
                                            );
                                          },
                                        ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // 4. Tombol "Lokasi Saya" (FAB di atas kartu bawah)
                Positioned(
                  right: AppSpacing.page,
                  bottom: 160,
                  child: FloatingActionButton.small(
                    heroTag: 'my_location_btn',
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primary,
                    onPressed: _moveToCurrentLocation,
                    tooltip: 'Lokasi Saya',
                    child: const Icon(Icons.my_location),
                  ),
                ),

                // 5. Kartu Informasi Alamat dan Tombol Konfirmasi di Bagian Bawah
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppSpacing.section),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: AppColors.primary,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.small),
                              Expanded(
                                child: Text(
                                  viewModel.isFetchingAddress
                                      ? 'Mencari alamat...'
                                      : viewModel.currentAddress,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.page),
                          FilledButton(
                            onPressed: viewModel.isFetchingAddress
                                ? null
                                : _confirmSelection,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              minimumSize: const Size.fromHeight(
                                AppSpacing.buttonHeight,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radius),
                              ),
                            ),
                            child: const Text('Pilih Lokasi Ini'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
