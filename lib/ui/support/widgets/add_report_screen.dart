import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/support_report.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_colors.dart';
import '../view_models/add_report_viewmodel.dart';

/// Layar Buat Pengaduan Pelanggan yang menyerahkan aksi simpan ke [AddReportViewModel].
class AddReportScreen extends StatefulWidget {
  const AddReportScreen({super.key});

  @override
  State<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _imagePicker = ImagePicker();
  bool _isPickingPhoto = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final viewModel = context.read<AddReportViewModel>();
    await viewModel.submitReportCommand.execute((
      title: _titleController.text,
      description: _descController.text,
    ));
    if (!mounted) return;

    final result = viewModel.submitReportCommand.result;
    if (result is Ok<SupportReport>) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan pengaduan berhasil dikirim!'),
          backgroundColor: Color(0xFF28B957),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (mounted) {
        Navigator.pop(context, result.value);
      }
    } else if (result is Error<SupportReport>) {
      final msg = result.error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final viewModel = context.read<AddReportViewModel>();
    if (_isPickingPhoto || viewModel.isLoading) return;

    setState(() => _isPickingPhoto = true);
    viewModel.setPhotoError(null);
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (!mounted || picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      viewModel.setPickedPhoto(
        SupportReportPhotoUpload(
          bytes: bytes,
          fileName: picked.name.trim().isEmpty
              ? 'report_photo.jpg'
              : picked.name.trim(),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      viewModel.setPhotoError(
        'Gagal mengambil foto. Pastikan izin kamera/galeri tersedia.',
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AddReportViewModel>();
    const primaryColor = AppColors.primary;
    const bgColor = Color(0xFFF9FAFB);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text(
          'Buat Pengaduan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildBannerHeader(primaryColor),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kategori Masalah',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: viewModel.selectedCategory,
                      decoration: _inputDecoration(),
                      items: AddReportViewModel.categories
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(
                                e,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) viewModel.setCategory(v);
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Judul Keluhan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      maxLength: 50,
                      decoration: _inputDecoration(
                        hint: 'Contoh: Paket sayur asem bahan kurang',
                      ),
                      style: const TextStyle(fontSize: 12),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Judul keluhan wajib diisi';
                        }
                        if (v.trim().length < 10) {
                          return 'Judul minimal 10 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Rincian Masalah',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _descController,
                      maxLines: 4,
                      maxLength: 300,
                      decoration: _inputDecoration(
                        hint:
                            'Sertakan nomor pesanan dan jelaskan masalahnya...',
                      ),
                      style: const TextStyle(fontSize: 12),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Rincian masalah wajib diisi';
                        }
                        if (v.trim().length < 20) {
                          return 'Rincian minimal 20 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildPhotoSection(viewModel),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: viewModel.isLoading || _isPickingPhoto
                            ? null
                            : _submitReport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: viewModel.isLoading
                            ? const SizedBox()
                            : const Icon(
                                Icons.send,
                                size: 16,
                                color: Colors.white,
                              ),
                        label: viewModel.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Kirim Laporan Pengaduan',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection(AddReportViewModel viewModel) {
    final photo = viewModel.pickedPhoto;
    final isBusy = viewModel.isLoading || _isPickingPhoto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto Bukti (Opsional)',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih satu foto JPG, PNG, atau WEBP. Ukuran maksimal 5 MB.',
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
        if (photo != null) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              photo.bytes,
              width: double.infinity,
              height: 176,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 176,
                color: AppColors.fieldFill,
                alignment: Alignment.center,
                child: const Text(
                  'Pratinjau foto tidak tersedia.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            photo.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.photo_library_outlined, size: 17),
              label: Text(photo == null ? 'Galeri' : 'Ganti Foto'),
              onPressed: isBusy ? null : () => _pickPhoto(ImageSource.gallery),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.camera_alt_outlined, size: 17),
              label: const Text('Kamera'),
              onPressed: isBusy ? null : () => _pickPhoto(ImageSource.camera),
            ),
            if (photo != null)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, size: 17),
                label: const Text('Hapus Foto'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: isBusy ? null : viewModel.removePhoto,
              ),
          ],
        ),
        if (viewModel.photoError != null) ...[
          const SizedBox(height: 6),
          Text(
            viewModel.photoError!,
            style: const TextStyle(color: AppColors.error, fontSize: 11),
          ),
        ],
      ],
    );
  }

  Widget _buildBannerHeader(Color primaryColor) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.assignment_late_outlined,
                  color: Colors.white,
                  size: 12,
                ),
                SizedBox(width: 4),
                Text(
                  'Form Laporan',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Layanan Pengaduan Pelanggan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Silakan lengkapi form di bawah ini agar kami dapat membantu memecahkan masalah Anda.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF3F4F6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      counterStyle: const TextStyle(fontSize: 10, color: Colors.black54),
    );
  }
}
