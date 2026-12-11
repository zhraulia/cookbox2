/// Helper parsing JSON yang aman agar field hilang atau salah tipe melempar
/// [FormatException] yang jelas, bukan `TypeError` mentah.
abstract final class JsonHelpers {
  static String requireString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Field $key harus berupa string tidak kosong.');
  }

  static int requireInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toInt();
    throw FormatException('Field $key harus berupa angka.');
  }

  static int? optionalInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is num) return value.toInt();
    throw FormatException('Field $key harus berupa angka atau null.');
  }

  static double? optionalDouble(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    throw FormatException('Field $key harus berupa angka desimal atau null.');
  }

  static DateTime requireDateTime(Map<String, dynamic> json, String key) {
    final raw = requireString(json, key);
    return DateTime.parse(raw);
  }
}
