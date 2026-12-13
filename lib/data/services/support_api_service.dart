import '../../domain/models/faq_item.dart';
import '../../domain/models/support_report.dart';
import 'api_client.dart';

/// Service HTTP untuk endpoint FAQ dan laporan pengaduan.
class SupportApiService {
  const SupportApiService({required this.apiClient});

  final ApiClient apiClient;

  /// Mengambil FAQ, dengan filter kategori dan kata kunci opsional.
  Future<List<FaqItem>> fetchFaqs({
    String? category,
    String? query,
  }) async {
    final data = await apiClient.get(
      Uri(
        path: '/faqs',
        queryParameters: {'category': category ?? '', 'q': query ?? ''},
      ).toString(),
    );
    if (data is! List<dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format daftar FAQ dari server tidak valid.',
      );
    }

    try {
      return data.map((raw) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('Item FAQ bukan objek JSON.');
        }
        return FaqItem(
          id: _requiredString(raw, 'id'),
          category: _requiredString(raw, 'category'),
          question: _requiredString(raw, 'question'),
          answer: _requiredString(raw, 'answer'),
          iconName: _requiredString(raw, 'iconName'),
          colorHex: _requiredString(raw, 'colorHex'),
        );
      }).toList();
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data FAQ dari server tidak dapat dibaca.',
      );
    }
  }

  /// Mengambil laporan pengguna yang sedang login.
  Future<List<SupportReport>> fetchReports({String? status}) async {
    final data = await apiClient.get(
      Uri(
        path: '/reports',
        queryParameters: {'status': status ?? ''},
      ).toString(),
    );
    if (data is! List<dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format daftar laporan dari server tidak valid.',
      );
    }

    try {
      return data.map((raw) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('Item laporan bukan objek JSON.');
        }
        return _parseReport(raw);
      }).toList();
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data laporan dari server tidak dapat dibaca.',
      );
    }
  }

  /// Mengirim laporan baru dan membaca objek laporan hasil respons server.
  Future<SupportReport> createReport({
    required String category,
    required String title,
    required String description,
    SupportReportPhotoUpload? photo,
  }) async {
    final dynamic data;
    if (photo != null) {
      data = await apiClient.sendMultipart(
        'POST',
        '/reports',
        fields: {
          'category': category,
          'title': title,
          'description': description,
        },
        fileFieldName: 'photo',
        fileBytes: photo.bytes,
        fileName: photo.fileName,
      );
    } else {
      data = await apiClient.post(
        '/reports',
        body: {
          'category': category,
          'title': title,
          'description': description,
        },
      );
    }
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Format respons laporan dari server tidak valid.',
      );
    }

    try {
      return _parseReport(data);
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESPONSE',
        message: 'Data laporan dari server tidak dapat dibaca.',
      );
    }
  }

  SupportReport _parseReport(Map<String, dynamic> json) {
    return SupportReport(
      id: _requiredString(json, 'id'),
      category: _requiredString(json, 'category'),
      title: _requiredString(json, 'title'),
      description: _requiredString(json, 'description'),
      status: _requiredString(json, 'status'),
      adminReply: _optionalString(json, 'adminReply'),
      repliedAt: _optionalDateTime(json, 'repliedAt'),
      createdAt: _optionalDateTime(json, 'createdAt'),
      photoUrl: _optionalString(json, 'photoUrl'),
    );
  }

  String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String) {
      throw FormatException('Nilai $key tidak valid.');
    }
    return value;
  }

  String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('Nilai $key tidak valid.');
    }
    return value;
  }

  DateTime? _optionalDateTime(Map<String, dynamic> json, String key) {
    final value = _optionalString(json, key);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('Waktu $key tidak valid.');
    }
    return parsed;
  }
}
