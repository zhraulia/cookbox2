import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../data/repositories/faq_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/support_report.dart';
import '../../../routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/widgets/state_views.dart';

/// Layar detail laporan pengaduan yang dimuat berdasarkan kode laporan.
class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({
    super.key,
    required this.reportId,
    required this.faqRepository,
  });

  final String reportId;
  final FaqRepository faqRepository;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  SupportReport? _report;
  String? _errorMessage;
  bool _isLoading = true;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _notFound = false;
    });

    try {
      final reports = await widget.faqRepository.fetchReports();
      final report = reports.where((item) => item.id == widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = report.isEmpty ? null : report.first;
        _notFound = report.isEmpty;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Detail laporan belum dapat dimuat. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Laporan'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingView(message: 'Memuat detail laporan...');
    }
    if (_errorMessage != null) {
      return _buildUnavailable(_errorMessage!, retry: _loadReport);
    }
    if (_notFound || _report == null) {
      return _buildUnavailable('Laporan tidak ditemukan.');
    }

    final report = _report!;
    final photoUrl = ApiConfig.resolveMediaUrl(report.photoUrl);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.id,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detailRow('Kategori', report.category),
                  _detailRow('Judul', report.title),
                  _detailRow('Status', _statusLabel(report.status)),
                  _detailRow('Deskripsi', report.description),
                  if (report.createdAt != null)
                    _detailRow(
                      'Waktu laporan',
                      _formatDateTime(report.createdAt!),
                    ),
                  if (report.repliedAt != null)
                    _detailRow(
                      'Waktu balasan',
                      _formatDateTime(report.repliedAt!),
                    ),
                ],
              ),
            ),
          ),
          if (photoUrl != null) ...[
            const SizedBox(height: 16),
            Card(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Foto Bukti',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: double.infinity,
                        height: 220,
                        child: Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: AppColors.fieldFill,
                                alignment: Alignment.center,
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: AppColors.muted,
                                      size: 32,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Foto bukti tidak dapat dimuat.',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (report.adminReply?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 16),
            Card(
              color: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.support_agent, color: AppColors.primary),
                        SizedBox(width: 8),
                        Text(
                          'Balasan Admin',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(report.adminReply!),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnavailable(String message, {VoidCallback? retry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, size: 56, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (retry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton(onPressed: _goBack, child: const Text('Kembali')),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: AppColors.ink)),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase().trim()) {
      case 'diproses':
        return 'Diproses';
      case 'dibalas':
        return 'Dibalas';
      case 'selesai':
        return 'Selesai';
      default:
        return status;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.support,
        (_) => false,
      );
    }
  }
}
