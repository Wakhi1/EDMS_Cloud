/// A row from GET /api/capture-batches (or the detail view's batch fields)
/// — hand-rolled (no freezed/codegen), same convention as
/// CaptureBatchSummary: simple display shape, never edited or posted back.
class CaptureBatchRow {
  const CaptureBatchRow({
    required this.id,
    required this.batchNo,
    required this.source,
    required this.status,
    required this.pages,
    required this.documents,
    required this.successRate,
    this.startedAt,
    this.completedAt,
    this.createdBy,
  });

  final int id;
  final String batchNo;
  final String source;
  final String status;
  final int pages;
  final int documents;
  final double successRate;
  final String? startedAt;
  final String? completedAt;
  final String? createdBy;

  factory CaptureBatchRow.fromJson(Map<String, dynamic> json) {
    return CaptureBatchRow(
      id: _asInt(json['id']),
      batchNo: json['batch_no'] as String,
      source: json['source'] as String,
      status: json['status'] as String,
      pages: _asInt(json['pages']),
      documents: _asInt(json['documents']),
      successRate: _asDouble(json['success_rate']),
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      createdBy: json['created_by'] as String?,
    );
  }
}

class CaptureBatchItem {
  const CaptureBatchItem({
    required this.id,
    required this.sourceFileName,
    required this.status,
    this.errorMessage,
    this.documentId,
    this.recordNo,
    this.title,
  });

  final int id;
  final String sourceFileName;
  final String status;
  final String? errorMessage;
  final int? documentId;
  final String? recordNo;
  final String? title;

  factory CaptureBatchItem.fromJson(Map<String, dynamic> json) {
    return CaptureBatchItem(
      id: _asInt(json['id']),
      sourceFileName: json['source_file_name'] as String,
      status: json['status'] as String,
      errorMessage: json['error_message'] as String?,
      documentId: json['document_id'] == null ? null : _asInt(json['document_id']),
      recordNo: json['record_no'] as String?,
      title: json['title'] as String?,
    );
  }
}

class CaptureBatchDetail {
  const CaptureBatchDetail({required this.batch, required this.items});

  final CaptureBatchRow batch;
  final List<CaptureBatchItem> items;

  factory CaptureBatchDetail.fromJson(Map<String, dynamic> json) {
    return CaptureBatchDetail(
      batch: CaptureBatchRow.fromJson(json),
      items: (json['items'] as List).cast<Map<String, dynamic>>().map(CaptureBatchItem.fromJson).toList(),
    );
  }
}

class CaptureConnectorStatus {
  const CaptureConnectorStatus({
    required this.id,
    required this.name,
    required this.status,
    this.lastSyncAt,
    this.enabled = false,
    this.destinationSet = false,
    this.pollEvery,
  });

  final String id;
  final String name;
  final String status;
  final String? lastSyncAt;
  final bool enabled;

  /// Whether a destination Repository folder is chosen — nothing is captured without one.
  final bool destinationSet;

  /// e.g. "20 s" / "15 min".
  final String? pollEvery;

  factory CaptureConnectorStatus.fromJson(Map<String, dynamic> json) {
    return CaptureConnectorStatus(
      id: json['id'] as String,
      name: json['name'] as String,
      status: json['status'] as String,
      lastSyncAt: json['last_sync_at'] as String?,
      enabled: json['enabled'] == true,
      destinationSet: json['destinationSet'] == true,
      pollEvery: json['pollEvery'] as String?,
    );
  }
}

/// One file a channel captured (GET /api/capture-batches/items).
class CapturedFile {
  const CapturedFile({
    required this.id,
    required this.fileName,
    required this.status,
    required this.source,
    required this.batchId,
    required this.batchNo,
    this.errorMessage,
    this.capturedAt,
    this.documentId,
    this.recordNo,
    this.title,
    this.documentStatus,
    this.folderPath,
    this.mimeType,
    this.sizeBytes,
    this.pageCount,
    this.textChars,
    this.retentionClass,
  });

  final int id;
  final String fileName;

  /// succeeded | failed | duplicate.
  final String status;
  final String source;
  final int batchId;
  final String batchNo;
  final String? errorMessage;
  final DateTime? capturedAt;
  final int? documentId;
  final String? recordNo;
  final String? title;
  final String? documentStatus;
  final String? folderPath;
  final String? mimeType;
  final int? sizeBytes;
  final int? pageCount;

  /// Characters of searchable text read from the file (text layer or OCR);
  /// 0 = nothing could be read, null = no record was created.
  final int? textChars;

  /// The record's retention class, if any (chosen at upload or its folder's).
  final String? retentionClass;

  factory CapturedFile.fromJson(Map<String, dynamic> json) {
    return CapturedFile(
      id: _asInt(json['id']),
      fileName: '${json['fileName'] ?? ''}',
      status: '${json['status'] ?? ''}',
      source: '${json['source'] ?? ''}',
      batchId: _asInt(json['batchId']),
      batchNo: '${json['batchNo'] ?? ''}',
      errorMessage: json['errorMessage'] as String?,
      capturedAt: DateTime.tryParse('${json['capturedAt']}'),
      documentId: json['documentId'] == null ? null : _asInt(json['documentId']),
      recordNo: json['recordNo'] as String?,
      title: json['title'] as String?,
      documentStatus: json['documentStatus'] as String?,
      folderPath: json['folderPath'] as String?,
      mimeType: json['mimeType'] as String?,
      sizeBytes: json['sizeBytes'] == null ? null : _asInt(json['sizeBytes']),
      pageCount: json['pageCount'] == null ? null : _asInt(json['pageCount']),
      textChars: json['documentId'] == null ? null : (json['textChars'] == null ? 0 : _asInt(json['textChars'])),
      retentionClass: json['retentionClass'] as String?,
    );
  }
}

/// A file sitting in the watched folder on the server.
class ServerFile {
  const ServerFile({required this.name, required this.size, required this.modifiedAt, this.mimeType});

  final String name;
  final int size;
  final DateTime? modifiedAt;
  final String? mimeType;

  factory ServerFile.fromJson(Map<String, dynamic> json) => ServerFile(
    name: '${json['name']}',
    size: _asInt(json['size']),
    modifiedAt: DateTime.tryParse('${json['modifiedAt']}'),
    mimeType: json['mimeType'] as String?,
  );
}

/// GET /api/capture-batches/watched-folder/files.
class WatchedFolderFiles {
  const WatchedFolderFiles({
    required this.root,
    required this.inbox,
    required this.processed,
    required this.failed,
    required this.inboxCount,
    required this.processedCount,
    required this.failedCount,
    required this.enabled,
    required this.destinationSet,
  });

  final String root;
  final List<ServerFile> inbox;
  final List<ServerFile> processed;
  final List<ServerFile> failed;
  final int inboxCount;
  final int processedCount;
  final int failedCount;
  final bool enabled;
  final bool destinationSet;

  List<ServerFile> area(String name) => switch (name) {
    'inbox' => inbox,
    'processed' => processed,
    _ => failed,
  };

  factory WatchedFolderFiles.fromJson(Map<String, dynamic> json) {
    List<ServerFile> files(String key) => [for (final f in (json[key] as List? ?? const [])) ServerFile.fromJson(f as Map<String, dynamic>)];
    return WatchedFolderFiles(
      root: '${json['root'] ?? ''}',
      inbox: files('inbox'),
      processed: files('processed'),
      failed: files('failed'),
      inboxCount: _asInt(json['inboxCount']),
      processedCount: _asInt(json['processedCount']),
      failedCount: _asInt(json['failedCount']),
      enabled: json['enabled'] == true,
      destinationSet: json['destinationSet'] == true,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}
