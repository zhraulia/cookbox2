/// Satu titik konversi antara label UI checkout dan nilai baku kontrak API.
const Map<String, String> _deliveryLabelToApi = {
  'Diantar ke Alamat': 'diantar',
  'Ambil ke UMKM': 'ambil_sendiri',
};

const Map<String, String> _deliveryApiToLabel = {
  'diantar': 'Diantar ke Alamat',
  'ambil_sendiri': 'Ambil ke UMKM',
};

const Map<String, String> _paymentLabelToApi = {
  'QRIS/Saldo Digital': 'qris',
  'Transfer Bank Virtual Account': 'transfer_va',
  'Tunai Saat Terima/COD': 'cod',
};

const Map<String, String> _paymentApiToLabel = {
  'qris': 'QRIS/Saldo Digital',
  'transfer_va': 'Transfer Bank Virtual Account',
  'cod': 'Tunai Saat Terima/COD',
};

/// Mengubah label metode pengantaran di UI menjadi nilai baku API.
String deliveryMethodToApi(String label) {
  final value = _deliveryLabelToApi[label];
  if (value == null) {
    throw FormatException('Label metode pengantaran tidak dikenal: $label');
  }
  return value;
}

/// Mengubah nilai baku metode pengantaran dari API menjadi label UI.
String deliveryMethodFromApi(String value) {
  final label = _deliveryApiToLabel[value];
  if (label == null) {
    throw FormatException('Nilai metode pengantaran tidak dikenal: $value');
  }
  return label;
}

/// Mengubah label metode pembayaran di UI menjadi nilai baku API.
String paymentMethodToApi(String label) {
  final value = _paymentLabelToApi[label];
  if (value == null) {
    throw FormatException('Label metode pembayaran tidak dikenal: $label');
  }
  return value;
}

/// Mengubah nilai baku metode pembayaran dari API menjadi label UI.
String paymentMethodFromApi(String value) {
  final label = _paymentApiToLabel[value];
  if (label == null) {
    throw FormatException('Nilai metode pembayaran tidak dikenal: $value');
  }
  return label;
}
