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

  /// HIGH wajib dialog konfirmasi kedua yang memuat total biaya/dampak.
  bool get needsDoubleConfirmation => this == RiskLevel.high;
}
