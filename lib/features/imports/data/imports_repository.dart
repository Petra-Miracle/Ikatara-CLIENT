import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';

/// Batas file di aplikasi (sama dengan backend: 3 MB).
const maxReportBytes = 3 * 1024 * 1024;
const reportExtensions = ['csv', 'xlsx'];

/// File laporan yang dipilih penjual.
class ReportFile {
  const ReportFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Field Ikatera yang bisa dipetakan (daftar dari backend `fields`).
class ImportFieldInfo {
  const ImportFieldInfo({required this.key, required this.label, required this.required});

  final String key;
  final String label;
  final bool required;
}

/// Hasil `POST /imports/preview`.
class ImportPreview {
  const ImportPreview({
    required this.fileName,
    required this.rowCount,
    required this.headers,
    required this.mapping,
    required this.missing,
    required this.personalColumns,
    required this.unusedColumns,
    required this.preview,
    required this.fields,
  });

  final String fileName;
  final int rowCount;
  final List<String> headers;

  /// field → judul kolom di file.
  final Map<String, String> mapping;
  final List<String> missing;
  final List<String> personalColumns;
  final List<String> unusedColumns;
  final List<List<String>> preview;
  final List<ImportFieldInfo> fields;

  /// Kolom yang boleh dipilih (data pribadi pembeli tidak pernah boleh).
  List<String> get selectableHeaders => [for (final h in headers) if (!personalColumns.contains(h)) h];

  /// Contoh isi kolom dari baris pertama (kolom pribadi sudah disamarkan server).
  String? sampleOf(String header) {
    final i = headers.indexOf(header);
    if (i < 0 || preview.isEmpty || i >= preview.first.length) return null;
    final v = preview.first[i];
    return v.isEmpty ? null : v;
  }

  factory ImportPreview.fromJson(Json json) {
    final mapping = <String, String>{};
    asJson(json['mapping']).forEach((k, v) {
      if (v is String) mapping[k] = v;
    });
    return ImportPreview(
      fileName: readString(json, 'fileName') ?? '',
      rowCount: readInt(json, 'rowCount') ?? 0,
      headers: readStrings(json, 'headers'),
      mapping: mapping,
      missing: readStrings(json, 'missing'),
      personalColumns: readStrings(json, 'personalColumns'),
      unusedColumns: readStrings(json, 'unusedColumns'),
      preview: [
        for (final row in (json['preview'] is List ? json['preview'] as List : const []))
          if (row is List) [for (final c in row) c?.toString() ?? ''],
      ],
      fields: [
        for (final f in asJsonList(json['fields']))
          if (readString(f, 'key') case final key?)
            ImportFieldInfo(key: key, label: readString(f, 'label') ?? key, required: readBool(f, 'required')),
      ],
    );
  }
}

class ImportRowError {
  const ImportRowError({required this.row, required this.message});

  final int row;
  final String message;
}

/// Hasil `POST /imports`.
class ImportResult {
  const ImportResult({
    required this.storeName,
    required this.marketplace,
    required this.storeCreated,
    required this.ordersImported,
    required this.ordersAlreadyImported,
    required this.rowsImported,
    required this.rowsSkipped,
    required this.errors,
    required this.unknownStatuses,
    required this.unmatchedProducts,
    required this.importedAt,
    required this.summary,
  });

  final String storeName;
  final Marketplace? marketplace;
  final bool storeCreated;
  final int ordersImported;
  final int ordersAlreadyImported;
  final int rowsImported;
  final int rowsSkipped;
  final List<ImportRowError> errors;
  final List<String> unknownStatuses;
  final List<String> unmatchedProducts;
  final DateTime importedAt;
  final String summary;

  factory ImportResult.fromJson(Json json) => ImportResult(
        storeName: readString(json, 'storeName') ?? '',
        marketplace: Marketplace.tryFromApi(json['marketplace']),
        storeCreated: readBool(json, 'storeCreated'),
        ordersImported: readInt(json, 'ordersImported') ?? 0,
        ordersAlreadyImported: readInt(json, 'ordersAlreadyImported') ?? 0,
        rowsImported: readInt(json, 'rowsImported') ?? 0,
        rowsSkipped: readInt(json, 'rowsSkipped') ?? 0,
        errors: [
          for (final e in asJsonList(json['errors']))
            ImportRowError(row: readInt(e, 'row') ?? 0, message: readString(e, 'message') ?? ''),
        ],
        unknownStatuses: readStrings(json, 'unknownStatuses'),
        unmatchedProducts: readStrings(json, 'unmatchedProducts'),
        importedAt: readDate(json, 'importedAt') ?? DateTime.now(),
        summary: readString(json, 'summary') ?? 'Laporan berhasil diimpor.',
      );
}

/// Riwayat impor (`GET /imports`).
class ImportJob {
  const ImportJob({
    required this.id,
    required this.fileName,
    required this.storeName,
    required this.marketplace,
    required this.rowsImported,
    required this.rowsSkipped,
    required this.createdAt,
    this.periodStart,
    this.periodEnd,
  });

  final String id;
  final String fileName;
  final String storeName;
  final Marketplace? marketplace;
  final int rowsImported;
  final int rowsSkipped;
  final DateTime createdAt;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  static ImportJob? fromJson(Json json) {
    final id = readString(json, 'id');
    final createdAt = readDate(json, 'createdAt');
    if (id == null || createdAt == null) return null;
    return ImportJob(
      id: id,
      fileName: readString(json, 'fileName') ?? '',
      storeName: readString(json, 'storeName') ?? '',
      marketplace: Marketplace.tryFromApi(json['marketplace']),
      rowsImported: readInt(json, 'rowsImported') ?? 0,
      rowsSkipped: readInt(json, 'rowsSkipped') ?? 0,
      createdAt: createdAt,
      periodStart: readDate(json, 'periodStart'),
      periodEnd: readDate(json, 'periodEnd'),
    );
  }
}

class ImportsRepository {
  ImportsRepository(this._api);

  final ApiClient _api;

  Future<ImportPreview> preview(ReportFile file) => _api.post(
        '/imports/preview',
        body: {'fileName': file.name, 'contentBase64': base64Encode(file.bytes)},
        parse: (d) => ImportPreview.fromJson(asJson(d)),
      );

  Future<ImportResult> importFile(
    ReportFile file, {
    required Marketplace marketplace,
    required String storeName,
    required Map<String, String> mapping,
  }) =>
      _api.post(
        '/imports',
        body: {
          'fileName': file.name,
          'contentBase64': base64Encode(file.bytes),
          'marketplace': marketplace.apiValue,
          'storeName': storeName,
          'mapping': mapping,
        },
        parse: (d) => ImportResult.fromJson(asJson(d)),
      );

  Future<List<ImportJob>> list() => _api.get(
        '/imports',
        parse: (d) => [for (final j in asJsonList(asJson(d)['imports'])) ?ImportJob.fromJson(j)],
      );

  /// Teks template CSV Ikatera.
  Future<String> template() => _api.get('/imports/template', parse: (d) => readString(asJson(d), 'content') ?? '');
}

final importsRepositoryProvider = Provider<ImportsRepository>((ref) => ImportsRepository(ref.watch(apiClientProvider)));

/// Pemilih file (bisa diganti di tes). null = penjual membatalkan.
typedef ReportFilePicker = Future<ReportFile?> Function();

final reportFilePickerProvider = Provider<ReportFilePicker>((ref) => () async {
      final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: reportExtensions);
      if (file == null) return null;
      return ReportFile(name: file.name, bytes: await file.readAsBytes());
    });
