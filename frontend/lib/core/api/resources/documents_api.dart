import 'dart:convert';

import 'package:dio/dio.dart';

import '../../models/document_record.dart';
import '../../models/ocr_preview_result.dart';
import '../api_client.dart';
import '../endpoints.dart';

/// Mirrors backend/routes/documents.routes.js.
class DocumentsApi {
  DocumentsApi(this._client);

  final ApiClient _client;

  /// GET /api/documents — flat list, max 200 rows, no pagination. Filtering
  /// is via named query params, all optional.
  Future<List<DocumentRecord>> search({
    String? q,
    int? folderId,
    int? departmentId,
    String? status,
    int? documentTypeId,
    int? captureBatchId,
    String? retention,
    int? clientId,
    int? ownerId,
    int? limit,
  }) async {
    final response = await _client.get(
      Endpoints.documents,
      queryParameters: {
        if (q != null && q.isNotEmpty) 'q': q,
        'folderId': ?folderId,
        'departmentId': ?departmentId,
        if (status != null && status.isNotEmpty) 'status': status,
        'documentTypeId': ?documentTypeId,
        'captureBatchId': ?captureBatchId,
        if (retention != null && retention.isNotEmpty) 'retention': retention,
        'clientId': ?clientId,
        'ownerId': ?ownerId,
        'limit': ?limit,
      },
    );
    return _client.unwrapList(response, DocumentRecord.fromJson);
  }

  Future<DocumentRecord> getById(int id) async {
    final response = await _client.get(Endpoints.documentById('$id'));
    return _client.unwrap(response, (data) => DocumentRecord.fromJson(data as Map<String, dynamic>));
  }

  /// GET /api/documents/:id/ocr-text — separate from [getById] since
  /// ocr_text is MEDIUMTEXT; fetched lazily only when the viewer's
  /// "Extracted text" panel is opened.
  Future<String?> ocrText(int id) async {
    final response = await _client.get(Endpoints.documentOcrText('$id'));
    return _client.unwrap(response, (data) => (data as Map<String, dynamic>)['text'] as String?);
  }

  /// GET /api/documents/:id/content — the whole decrypted file, buffered in
  /// one response (no range/streaming support server-side). [reason] is
  /// required by the backend when the document's classification is
  /// 'confidential' (else 400).
  /// [download]: a save-to-disk copy, which needs the "download" capability
  /// (preview only needs "preview" — a record can be viewable but not
  /// downloadable).
  Future<({List<int> bytes, String? contentType, String? fileName})> content(int id, {String? reason, bool download = false}) async {
    final response = await _client.get(
      Endpoints.documentContent('$id'),
      queryParameters: {if (reason != null && reason.isNotEmpty) 'reason': reason, if (download) 'download': '1'},
      options: Options(responseType: ResponseType.bytes),
    );
    final contentType = response.headers.value('content-type');
    final disposition = response.headers.value('content-disposition');
    final fileName = _fileNameFrom(disposition);
    return (bytes: (response.data as List<int>?) ?? const [], contentType: contentType, fileName: fileName);
  }

  static String? _fileNameFrom(String? contentDisposition) {
    if (contentDisposition == null) return null;
    final match = RegExp('filename="?([^"]+)"?').firstMatch(contentDisposition);
    return match?.group(1);
  }

  /// POST /api/documents — multipart. Registers a new record: encrypts the
  /// file, uploads it, writes version 1. [recordIndexId] must name an
  /// available admin-issued index (GET /api/record-indexes/available) — the
  /// backend claims it atomically and returns 409 if it was just claimed by
  /// someone else; callers should refresh the available list and let the
  /// user reselect (see Smart Upload's commit flow).
  Future<({int id, String recordNo, int versionId})> create({
    required int recordIndexId,
    required String title,
    required int documentTypeId,
    required int folderId,
    int? departmentId,
    String? memberNumber,
    String? memberName,
    String? classification,
    int? retentionClassId,
    String? storageProviderId,
    String? storagePrefix,
    List<({String label, String value})>? customFields,
    bool allowDuplicate = false,
    required List<int> fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    final formData = FormData.fromMap({
      'recordIndexId': '$recordIndexId',
      'title': title,
      'documentTypeId': '$documentTypeId',
      'folderId': '$folderId',
      if (departmentId != null) 'departmentId': '$departmentId',
      if (memberNumber != null && memberNumber.isNotEmpty) 'memberNumber': memberNumber,
      if (memberName != null && memberName.isNotEmpty) 'memberName': memberName,
      if (classification != null && classification.isNotEmpty) 'classification': classification,
      if (retentionClassId != null) 'retentionClassId': '$retentionClassId',
      if (storageProviderId != null && storageProviderId.isNotEmpty) 'storageProviderId': storageProviderId,
      if (storagePrefix != null && storagePrefix.isNotEmpty) 'storagePrefix': storagePrefix,
      if (customFields != null && customFields.isNotEmpty)
        'customFields': jsonEncode(customFields.map((f) => {'label': f.label, 'value': f.value}).toList()),
      if (allowDuplicate) 'allowDuplicate': 'true',
      'file': MultipartFile.fromBytes(fileBytes, filename: fileName, contentType: DioMediaType.parse(mimeType)),
    });
    final response = await _client.post(Endpoints.documents, data: formData);
    return _client.unwrap(response, (data) {
      final json = data as Map<String, dynamic>;
      return (id: json['id'] as int, recordNo: json['recordNo'] as String, versionId: json['versionId'] as int);
    });
  }

  /// POST /api/documents/ocr-preview — stateless, writes nothing. Used by
  /// Smart Upload to populate suggested fields before the user commits.
  Future<OcrPreviewResult> ocrPreview({
    required List<int> fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(fileBytes, filename: fileName, contentType: DioMediaType.parse(mimeType)),
    });
    final response = await _client.post(Endpoints.documentsOcrPreview, data: formData);
    return _client.unwrap(response, (data) => OcrPreviewResult.fromJson(data as Map<String, dynamic>));
  }

  /// POST /api/documents/:id/declare-final — starts the retention clock:
  /// sets status='declared_final' and computes retention_due_at from the
  /// document's retention class. No body required.
  Future<void> declareFinal(int id) async {
    final response = await _client.post(Endpoints.documentDeclareFinal('$id'));
    _client.unwrap(response, (_) => null);
  }

  /// PUT /api/documents/:id — edits metadata only (title/type/folder/
  /// department/member fields/classification/retention class); never
  /// touches file content or versions. Also how Repository's drag-and-drop
  /// move between folders works — just a folderId-only call.
  Future<void> update(
    int id, {
    bool clearRetentionClass = false,
    String? title,
    int? documentTypeId,
    int? folderId,
    int? departmentId,
    String? memberNumber,
    String? memberName,
    String? classification,
    int? retentionClassId,
    String? watermarkMode,
  }) async {
    final response = await _client.put(
      Endpoints.documentById('$id'),
      data: {
        'title': ?title,
        'documentTypeId': ?documentTypeId,
        'folderId': ?folderId,
        'departmentId': ?departmentId,
        'memberNumber': ?memberNumber,
        'memberName': ?memberName,
        'classification': ?classification,
        'retentionClassId': ?retentionClassId,
        if (clearRetentionClass) 'retentionClassId': null,
        'watermarkMode': ?watermarkMode,
      },
    );
    _client.unwrap(response, (_) => null);
  }

  /// POST /api/documents/bulk/link — files many records under a client
  /// and/or department at once. Pass `clearClient` to unlink from any
  /// client. Returns how many were updated and the record numbers skipped.
  Future<({int updated, List<String> skipped})> bulkLink(List<int> documentIds, {int? clientId, bool clearClient = false, int? departmentId}) async {
    final response = await _client.post(
      '/api/documents/bulk/link',
      data: {
        'documentIds': documentIds,
        if (clientId != null || clearClient) 'clientId': clientId,
        'departmentId': ?departmentId,
      },
    );
    return _client.unwrap(response, (data) {
      final json = data as Map<String, dynamic>;
      return (updated: (json['updated'] as num?)?.toInt() ?? 0, skipped: [for (final s in (json['skipped'] as List? ?? const [])) '$s']);
    });
  }

  /// POST /api/documents/bulk/retention-class — assigns (or, with null,
  /// removes) one retention class on many records in one request. Returns
  /// how many were updated and the record numbers skipped (no edit access
  /// or already disposed).
  Future<({int updated, List<String> skipped})> setRetentionClass(List<int> documentIds, int? retentionClassId) async {
    final response = await _client.post(
      Endpoints.documentsBulkRetentionClass,
      data: {'documentIds': documentIds, 'retentionClassId': retentionClassId},
    );
    return _client.unwrap(response, (data) {
      final m = (data as Map?) ?? const {};
      return (updated: (m['updated'] as num?)?.toInt() ?? 0, skipped: [for (final s in (m['skipped'] as List? ?? const [])) '$s']);
    });
  }

  /// DELETE /api/documents/:id — soft-delete: archives the record (never a
  /// hard delete — this app never destroys a registered record outright,
  /// only via the separate, deliberate Retention & Disposal flow). Archived
  /// records are Repository's recycle bin; see [restore].
  Future<void> delete(int id) async {
    final response = await _client.delete(Endpoints.documentById('$id'));
    _client.unwrap(response, (_) => null);
  }

  /// POST /api/documents/:id/restore — takes a record out of the recycle
  /// bin (status back to 'draft'). Refused if it isn't currently archived.
  Future<void> restore(int id) async {
    final response = await _client.post(Endpoints.documentRestore('$id'));
    _client.unwrap(response, (_) => null);
  }

  /// POST /api/documents/recycle-bin/empty — permanently disposes every
  /// archived record the caller has edit access to. Returns how many were
  /// actually disposed (some may be skipped for lack of access).
  Future<int> emptyRecycleBin() async {
    final response = await _client.post(Endpoints.documentsEmptyRecycleBin);
    return _client.unwrap(response, (data) => (data as Map<String, dynamic>)['disposed'] as int);
  }
}
