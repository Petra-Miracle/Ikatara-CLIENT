/// Tingkat risiko tool agen, sama dengan `RiskLevel` di backend
/// (`D:\Ikatara-BACKEND\docs\api.md`). Nilai API: `LOW` / `MEDIUM` / `HIGH`.
enum RiskLevel {
  low,
  medium,
  high;

  static RiskLevel fromApi(String value) {
    switch (value) {
      case 'LOW':
        return RiskLevel.low;
      case 'MEDIUM':
        return RiskLevel.medium;
      case 'HIGH':
        return RiskLevel.high;
    }
    throw FormatException('Tingkat risiko tidak dikenal: $value');
  }

  /// Versi aman untuk data dari server. Nilai tak dikenal dianggap HIGH:
  /// lebih baik minta konfirmasi ganda daripada meremehkan risiko.
  static RiskLevel tryFromApi(Object? value) => switch (value) {
        'LOW' => RiskLevel.low,
        'MEDIUM' => RiskLevel.medium,
        _ => RiskLevel.high,
      };

  /// HIGH wajib dialog konfirmasi kedua yang memuat total biaya/dampak.
  bool get needsDoubleConfirmation => this == RiskLevel.high;
}
