import 'package:dio/dio.dart';

import '../../models/capture_batch_row.dart';
import '../../models/capture_batch_summary.dart';
import '../api_client.dart';
import '../endpoints.dart';

/// Mirrors backend/routes/capture.routes.js.
class CaptureBatchesApi {
  CaptureBatchesApi(this._client);

  final ApiClient _client;

  Future<List<CaptureBatchSummary>> summary() async {
    final response = await _client.get(Endpoints.captureBatchesSummary);
    return _client.unwrapList(response, CaptureBatchSummary.fromJson);
  }

  Future<List<CaptureBatchRow>> list({String? source, String? status, String? from, String? to}) async {
    final response = await _client.get(
      Endpoints.captureBatches,
      queryParameters: {'source': ?source, 'status': ?status, 'from': ?from, 'to': ?to},
    );
    return _client.unwrapList(response, CaptureBatchRow.fromJson);
  }

  Future<CaptureBatchDetail> detail(int id) async {
    final response = await _client.get(Endpoints.captureBatchById('$id'));
    return _client.unwrap(response, (data) => CaptureBatchDetail.fromJson(data as Map<String, dynamic>));
  }

  Future<List<CaptureConnectorStatus>> connectorStatus() async {
    final response = await _client.get(Endpoints.captureBatchesConnectorStatus);
    return _client.unwrapList(response, CaptureConnectorStatus.fromJson);
  }

  /// POST /api/capture-batches/upload — multipart, multiple files. [source]
  /// is 'manual_upload' or 'device_upload'.
  Future<({int batchId, String batchNo, int total, int succeeded, String status})> upload({
    required List<({List<int> bytes, String fileName, String mimeType})> files,
    required String source,
    required int folderId,
    int? documentTypeId,
    int? departmentId,
  }) async {
    final formData = FormData.fromMap({
      'source': source,
      'folderId': '$folderId',
      if (documentTypeId != null) 'documentTypeId': '$documentTypeId',
      // No department = the records belong to all departments.
      'departmentId': departmentId == null ? 'all' : '$departmentId',
      'files': [for (final f in files) MultipartFile.fromBytes(f.bytes, filename: f.fileName, contentType: DioMediaType.parse(f.mimeType))],
    });
    final response = await _client.post(Endpoints.captureBatchesUpload, data: formData);
    return _client.unwrap(response, (data) {
      final json = data as Map<String, dynamic>;
      return (
        batchId: json['batchId'] as int,
        batchNo: json['batchNo'] as String,
        total: json['total'] as int,
        succeeded: json['succeeded'] as int,
        status: json['status'] as String,
      );
    });
  }

  /// Retroactive manual stats-entry (no file upload) — see
  /// capture.routes.js's POST / doc comment for when this is used instead
  /// of [upload].
  Future<void> recordBatch({
    required String batchNo,
    required String source,
    required int pages,
    required int documents,
    required double successRate,
  }) async {
    final response = await _client.post(
      Endpoints.captureBatches,
      data: {'batchNo': batchNo, 'source': source, 'pages': pages, 'documents': documents, 'successRate': successRate},
    );
    _client.unwrap(response, (_) => null);
  }

  /// Files a channel captured. [source]: a capture source, or 'uploads' for manual + device uploads.
  Future<List<CapturedFile>> items({String? source, String? status, String? q}) async {
    final response = await _client.get(
      Endpoints.captureItems,
      queryParameters: {'source': ?source, 'status': ?status, if (q != null && q.isNotEmpty) 'q': q},
    );
    return _client.unwrapList(response, CapturedFile.fromJson);
  }

  /// Checks an intake connector now. Returns the server's summary message.
  Future<String> runConnector(String id) async {
    final response = await _client.post(Endpoints.captureConnectorRun(id));
    return _client.unwrap(response, (data) => '${(data as Map<String, dynamic>)['message'] ?? 'Done'}');
  }

  Future<WatchedFolderFiles> watchedFolderFiles() async {
    final response = await _client.get(Endpoints.watchedFolderFiles);
    return _client.unwrap(response, (data) => WatchedFolderFiles.fromJson(data as Map<String, dynamic>));
  }

  /// Drops files into the watched folder's inbox on the server.
  Future<List<String>> addToWatchedFolder(List<({List<int> bytes, String fileName, String mimeType})> files) async {
    final formData = FormData.fromMap({
      'files': [for (final f in files) MultipartFile.fromBytes(f.bytes, filename: f.fileName, contentType: DioMediaType.parse(f.mimeType))],
    });
    final response = await _client.post(Endpoints.watchedFolderFiles, data: formData);
    return _client.unwrap(response, (data) => [for (final s in ((data as Map<String, dynamic>)['saved'] as List? ?? const [])) '$s']);
  }

  Future<List<int>> watchedFolderFileBytes(String area, String name) async {
    final response = await _client.get(Endpoints.watchedFolderFile(area, name), options: Options(responseType: ResponseType.bytes));
    return (response.data as List<int>?) ?? const [];
  }

  Future<void> deleteWatchedFolderFile(String area, String name) async {
    final response = await _client.delete(Endpoints.watchedFolderFile(area, name));
    _client.unwrap(response, (_) => null);
  }

  /// POST /api/capture-batches/items/bulk-delete — removes capture entries
  /// (admin: capture "delete"). [withRecord] also moves the records they
  /// filed to the recycle bin (never for duplicates, which point at the
  /// original record).
  Future<({int deleted, int archived, List<String> skipped})> deleteItems(List<int> ids, {bool withRecord = false}) async {
    final response = await _client.post('/api/capture-batches/items/bulk-delete', data: {'ids': ids, 'withRecord': withRecord});
    return _client.unwrap(response, (data) {
      final m = (data as Map?) ?? const {};
      return (
        deleted: (m['deleted'] as num?)?.toInt() ?? 0,
        archived: (m['archived'] as num?)?.toInt() ?? 0,
        skipped: [for (final s in (m['skipped'] as List? ?? const [])) '$s'],
      );
    });
  }

  Future<void> requeueWatchedFolderFile(String area, String name) async {
    final response = await _client.post('${Endpoints.watchedFolderFile(area, name)}/requeue');
    _client.unwrap(response, (_) => null);
  }

  /// GET /api/capture-batches/export.csv — raw text/csv body, not the
  /// {success,data} envelope, same pattern as AuditApi.exportCsv().
  Future<({List<int> bytes, String fileName})> exportCsv() async {
    final response = await _client.get(
      Endpoints.captureBatchesExportCsv,
      options: Options(responseType: ResponseType.bytes),
    );
    return (bytes: (response.data as List<int>?) ?? const [], fileName: 'capture-batches-export.csv');
  }
}
