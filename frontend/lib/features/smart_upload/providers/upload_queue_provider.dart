import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/api/chunked_uploader.dart';
import '../../clients/checklists/checklist_data.dart';
import '../../clients/checklists/checklist_link_dialog.dart';
import '../../ocr/ocr_jobs.dart';
import '../../../core/models/folder_row.dart';
import '../../../core/models/ocr_preview_result.dart';
import '../../../core/models/record_index_row.dart';
import 'upload_batch_storage_provider.dart';

/// Available record_indexes for one document type, cached per type so
/// switching between two rows of the same type doesn't refetch. Watched
/// directly by the review table's per-row "Record index" dropdown.
final availableRecordIndexesProvider = FutureProvider.autoDispose.family<List<RecordIndexRow>, int>((ref, documentTypeId) {
  return ref.watch(recordIndexesApiProvider).available(documentTypeId);
});

/// Derives a cloud-safe storage prefix from a repository folder's display
/// path (e.g. "Pension Claims / 2026" -> "pension-claims/2026"), so picking/
/// creating a repository folder also determines where the bytes physically
/// land by default, with no separate decision required for the common case.
String sanitizeStoragePrefix(String folderPath) {
  return folderPath
      .split('/')
      .map((segment) => segment.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), ''))
      .where((segment) => segment.isNotEmpty)
      .join('/');
}

/// Stages of one file: uploading (chunked, resumable) → recognizing (quick
/// text read for type / member suggestions) → recognized (user reviews) →
/// committing (registering) → committed. Background OCR after that is
/// tracked separately (UploadRow.ocrStatus).
enum UploadRowStatus { queued, uploading, uploadFailed, recognizing, recognized, recognitionFailed, committing, committed, commitFailed }

/// One file in the Smart Upload review queue. Plain immutable class (no
/// freezed/codegen) — this is transient UI state, not an API DTO.
class UploadRow {
  const UploadRow({
    required this.localId,
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    this.status = UploadRowStatus.queued,
    this.error,
    this.extractedText,
    this.confidence,
    this.title = '',
    this.documentTypeId,
    this.folderId,
    this.memberNumber = '',
    this.classification = 'internal',
    this.retentionClassId,
    this.departmentId,
    this.clientId,
    this.recordIndexId,
    this.recordNo,
    this.customFields = const [],
    this.duplicateOf,
    this.allowDuplicate = false,
    this.uploadId,
    this.uploadSent = 0,
    this.uploadStartedMs,
    this.documentId,
    this.ocrJobId,
    this.ocrStatus,
    this.ocrProgress = 0,
    this.ocrPagesDone = 0,
    this.ocrPagesTotal,
    this.ocrError,
    this.checklist,
    this.checklistNote,
    this.checklistFailed = false,
  });

  final String localId;

  /// Completed (or partly sent) chunked upload — registration uses it instead of re-sending the file.
  final String? uploadId;
  final int uploadSent;
  final int? uploadStartedMs;

  /// The registered record (after commit).
  final int? documentId;

  /// Background OCR after registration: status 'queued' | 'running' | 'done' | 'failed' | 'cancelled'; null = none.
  final int? ocrJobId;
  final String? ocrStatus;
  final int ocrProgress;
  final int ocrPagesDone;
  final int? ocrPagesTotal;
  final String? ocrError;

  /// Client checklist item to file the record under once registered.
  final ChecklistTarget? checklist;

  /// Outcome of filing under [checklist] ("Filed as …" / the error).
  final String? checklistNote;
  final bool checklistFailed;

  double get uploadFraction => bytes.isEmpty ? 1 : (uploadSent / bytes.length).clamp(0.0, 1.0);
  bool get ocrActive => ocrStatus == 'queued' || ocrStatus == 'running';
  final List<int> bytes;
  final String fileName;
  final String mimeType;
  final UploadRowStatus status;
  final String? error;
  final String? extractedText;
  final int? confidence;
  final String title;
  final int? documentTypeId;
  final int? folderId;
  final String memberNumber;
  final String classification;

  /// Retention class chosen for this file; null = the destination folder's
  /// own retention class (the server applies it), if it has one.
  final int? retentionClassId;

  /// Department the record belongs to; null = all departments.
  final int? departmentId;

  /// CRM client the record is filed under; null = no client.
  final int? clientId;

  /// The admin-issued index the user picked from GET /available for this
  /// row's [documentTypeId] — required to commit. Cleared whenever
  /// [documentTypeId] changes, since an index belongs to exactly one type.
  final int? recordIndexId;

  /// Set only after a successful commit, from the server's response —
  /// distinct from [recordIndexId], which is the pre-commit selection.
  final String? recordNo;

  /// Set from ocr-preview's content-hash duplicate check, before commit.
  final DuplicateOfInfo? duplicateOf;

  /// User has acknowledged [duplicateOf] and wants to upload anyway.
  final bool allowDuplicate;

  /// Optional user-defined label:value tags — "custom indexing" beyond the
  /// fixed document_type/folder/member fields, searchable via
  /// document_custom_fields.
  final List<({String label, String value})> customFields;

  bool get needsAttention =>
      status == UploadRowStatus.uploadFailed || status == UploadRowStatus.recognitionFailed || status == UploadRowStatus.commitFailed || ocrStatus == 'failed' || checklistFailed;

  /// What still has to be filled in before this file can be registered.
  List<String> get missing => [
    if (documentTypeId == null) 'type',
    if (documentTypeId != null && recordIndexId == null) 'record no.',
    if (folderId == null) 'folder',
    if (duplicateOf != null && !allowDuplicate) 'duplicate confirmation',
  ];

  bool get isBusy => status == UploadRowStatus.uploading || status == UploadRowStatus.recognizing || status == UploadRowStatus.committing;

  /// Uploaded, recognised (or recognition/commit failed) and nothing missing.
  bool get isReady =>
      !isBusy &&
      status != UploadRowStatus.committed &&
      status != UploadRowStatus.queued &&
      status != UploadRowStatus.uploadFailed &&
      missing.isEmpty;

  UploadRow copyWith({
    UploadRowStatus? status,
    String? Function()? error,
    String? Function()? extractedText,
    int? Function()? confidence,
    String? title,
    int? Function()? documentTypeId,
    int? Function()? folderId,
    String? memberNumber,
    String? classification,
    int? Function()? retentionClassId,
    int? Function()? departmentId,
    int? Function()? clientId,
    int? Function()? recordIndexId,
    String? Function()? recordNo,
    List<({String label, String value})>? customFields,
    DuplicateOfInfo? Function()? duplicateOf,
    bool? allowDuplicate,
    String? Function()? uploadId,
    int? uploadSent,
    int? Function()? uploadStartedMs,
    int? Function()? documentId,
    int? Function()? ocrJobId,
    String? Function()? ocrStatus,
    int? ocrProgress,
    int? ocrPagesDone,
    int? Function()? ocrPagesTotal,
    String? Function()? ocrError,
    ChecklistTarget? Function()? checklist,
    String? Function()? checklistNote,
    bool? checklistFailed,
  }) {
    return UploadRow(
      localId: localId,
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      status: status ?? this.status,
      error: error != null ? error() : this.error,
      extractedText: extractedText != null ? extractedText() : this.extractedText,
      confidence: confidence != null ? confidence() : this.confidence,
      title: title ?? this.title,
      documentTypeId: documentTypeId != null ? documentTypeId() : this.documentTypeId,
      folderId: folderId != null ? folderId() : this.folderId,
      memberNumber: memberNumber ?? this.memberNumber,
      classification: classification ?? this.classification,
      retentionClassId: retentionClassId != null ? retentionClassId() : this.retentionClassId,
      departmentId: departmentId != null ? departmentId() : this.departmentId,
      clientId: clientId != null ? clientId() : this.clientId,
      recordIndexId: recordIndexId != null ? recordIndexId() : this.recordIndexId,
      recordNo: recordNo != null ? recordNo() : this.recordNo,
      customFields: customFields ?? this.customFields,
      duplicateOf: duplicateOf != null ? duplicateOf() : this.duplicateOf,
      allowDuplicate: allowDuplicate ?? this.allowDuplicate,
      uploadId: uploadId != null ? uploadId() : this.uploadId,
      uploadSent: uploadSent ?? this.uploadSent,
      uploadStartedMs: uploadStartedMs != null ? uploadStartedMs() : this.uploadStartedMs,
      documentId: documentId != null ? documentId() : this.documentId,
      ocrJobId: ocrJobId != null ? ocrJobId() : this.ocrJobId,
      ocrStatus: ocrStatus != null ? ocrStatus() : this.ocrStatus,
      ocrProgress: ocrProgress ?? this.ocrProgress,
      ocrPagesDone: ocrPagesDone ?? this.ocrPagesDone,
      ocrPagesTotal: ocrPagesTotal != null ? ocrPagesTotal() : this.ocrPagesTotal,
      ocrError: ocrError != null ? ocrError() : this.ocrError,
      checklist: checklist != null ? checklist() : this.checklist,
      checklistNote: checklistNote != null ? checklistNote() : this.checklistNote,
      checklistFailed: checklistFailed ?? this.checklistFailed,
    );
  }
}

/// Values applied to every file added to the queue (and, on request, to the
/// files already in it) so a batch is configured once, not file by file.
class UploadDefaults {
  const UploadDefaults({this.folderId, this.documentTypeId, this.classification = 'internal', this.retentionClassId, this.departmentId, this.clientId});

  final int? folderId;

  /// null = keep each file's auto-detected type.
  final int? documentTypeId;
  final String classification;

  /// null = each file takes its folder's retention class.
  final int? retentionClassId;

  /// null = all departments.
  final int? departmentId;

  /// null = no client link.
  final int? clientId;

  UploadDefaults copyWith({
    int? Function()? folderId,
    int? Function()? documentTypeId,
    String? classification,
    int? Function()? retentionClassId,
    int? Function()? departmentId,
    int? Function()? clientId,
  }) {
    return UploadDefaults(
      folderId: folderId != null ? folderId() : this.folderId,
      documentTypeId: documentTypeId != null ? documentTypeId() : this.documentTypeId,
      classification: classification ?? this.classification,
      retentionClassId: retentionClassId != null ? retentionClassId() : this.retentionClassId,
      departmentId: departmentId != null ? departmentId() : this.departmentId,
      clientId: clientId != null ? clientId() : this.clientId,
    );
  }
}

final uploadDefaultsProvider = StateProvider<UploadDefaults>((ref) => const UploadDefaults());

class UploadQueueNotifier extends Notifier<List<UploadRow>> {
  static final _random = Random();

  @override
  List<UploadRow> build() => const [];

  void addFiles(List<({List<int> bytes, String fileName, String mimeType})> files) {
    final defaults = ref.read(uploadDefaultsProvider);
    final newRows = [
      for (final f in files)
        UploadRow(
          localId: '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(100000)}',
          bytes: f.bytes,
          fileName: f.fileName,
          mimeType: f.mimeType,
          title: _titleFromFileName(f.fileName),
          folderId: defaults.folderId,
          documentTypeId: defaults.documentTypeId,
          classification: defaults.classification,
          retentionClassId: defaults.retentionClassId,
          departmentId: defaults.departmentId,
          clientId: defaults.clientId,
        ),
    ];
    state = [...state, ...newRows];
    for (final row in newRows) {
      _waiting.add(row.localId);
    }
    _pumpUploads();
  }

  // ── Upload (chunked, resumable) ──────────────────────────────────────

  /// Files uploading at once — more only splits a slow line between them.
  static const _parallelUploads = 2;
  final _waiting = <String>[];
  var _uploading = 0;
  final _cancelTokens = <String, CancelToken>{};

  void _pumpUploads() {
    while (_uploading < _parallelUploads && _waiting.isNotEmpty) {
      final id = _waiting.removeAt(0);
      if (!state.any((r) => r.localId == id)) continue;
      _uploading++;
      _uploadThenRecognize(id).whenComplete(() {
        _uploading--;
        _pumpUploads();
      });
    }
  }

  Future<void> _uploadThenRecognize(String localId) async {
    if (await _upload(localId)) await _runOcrPreview(localId);
  }

  /// Sends the file in chunks (resuming a partial upload); true when done.
  Future<bool> _upload(String localId) async {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    if (row == null) return false;
    final token = CancelToken();
    _cancelTokens[localId] = token;
    _updateRow(localId, (r) => r.copyWith(status: UploadRowStatus.uploading, error: () => null, uploadStartedMs: () => DateTime.now().millisecondsSinceEpoch));
    var lastPaint = 0;
    try {
      final uploadId = await ChunkedUploader(ref.read(apiClientProvider)).upload(
        row.bytes,
        fileName: row.fileName,
        mimeType: row.mimeType,
        resumeId: row.uploadId,
        cancelToken: token,
        onProgress: (sent, total) {
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastPaint < 150 && sent < total) return;
          lastPaint = now;
          _updateRow(localId, (r) => r.copyWith(uploadSent: sent));
        },
      );
      _updateRow(localId, (r) => r.copyWith(uploadId: () => uploadId, uploadSent: r.bytes.length, status: UploadRowStatus.queued));
      return true;
    } on UploadInterrupted catch (e) {
      if (token.isCancelled) return false;
      _updateRow(localId, (r) => r.copyWith(status: UploadRowStatus.uploadFailed, uploadId: () => e.uploadId, error: () => 'Upload stopped: ${e.message}'));
      return false;
    } finally {
      _cancelTokens.remove(localId);
    }
  }

  /// The Retry button: picks up from the stage that failed.
  Future<void> retry(String localId, {List<FolderRow>? folders}) async {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    if (row == null) return;
    switch (row.status) {
      case UploadRowStatus.uploadFailed:
        _waiting.add(localId);
        _pumpUploads();
      case UploadRowStatus.recognitionFailed:
        await _runOcrPreview(localId);
      case UploadRowStatus.commitFailed:
        if (folders != null) await _commitRow(localId, folders);
      case UploadRowStatus.committed:
        if (row.ocrStatus == 'failed') await retryOcr(localId);
        if (row.checklistFailed) await _fileUnderChecklist(localId);
      default:
        break;
    }
  }

  // ── Background OCR progress ──────────────────────────────────────────

  Timer? _ocrTimer;

  void _watchOcr() {
    _ocrTimer ??= Timer.periodic(const Duration(seconds: 3), (_) => _pollOcr());
  }

  Future<void> _pollOcr() async {
    final active = state.where((r) => r.ocrJobId != null && r.ocrActive).toList();
    if (active.isEmpty) {
      _ocrTimer?.cancel();
      _ocrTimer = null;
      return;
    }
    try {
      final jobs = await ref.read(ocrApiProvider).status(jobIds: [for (final r in active) r.ocrJobId!]);
      for (final j in jobs) {
        final row = state.where((r) => r.ocrJobId == j.id).firstOrNull;
        if (row == null) continue;
        _updateRow(
          row.localId,
          (r) => r.copyWith(
            ocrStatus: () => j.status,
            ocrProgress: j.status == 'done' ? 100 : j.progress,
            ocrPagesDone: j.pagesDone,
            ocrPagesTotal: () => j.pagesTotal,
            ocrError: () => j.error,
          ),
        );
      }
    } on ApiException {
      // Try again on the next tick.
    }
  }

  /// Runs OCR again for a registered file whose OCR failed.
  Future<void> retryOcr(String localId) async {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    if (row?.documentId == null) return;
    try {
      final r = await ref.read(ocrApiProvider).run([row!.documentId!]);
      if (r.jobs.isEmpty) throw ApiException(message: r.message.isEmpty ? 'OCR was not queued' : r.message);
      final job = r.jobs.first;
      _updateRow(localId, (x) => x.copyWith(ocrJobId: () => job.id, ocrStatus: () => job.status, ocrProgress: job.progress, ocrError: () => null));
      _watchOcr();
    } on ApiException catch (e) {
      _updateRow(localId, (x) => x.copyWith(ocrStatus: () => 'failed', ocrError: () => e.message));
    }
  }

  // ── Client checklist filing ──────────────────────────────────────────

  /// Files the row under a client (and optionally a checklist item) once it is registered.
  void setChecklistTarget(String localId, ChecklistTarget? target) {
    _updateRow(
      localId,
      (r) => r.copyWith(checklist: () => target, clientId: target == null ? null : () => target.clientId, checklistNote: () => null, checklistFailed: false),
    );
  }

  Future<void> _fileUnderChecklist(String localId) async {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    final target = row?.checklist;
    if (row?.documentId == null || target?.checklistId == null || target?.itemId == null) return;
    try {
      final change = await ref.read(checklistsApiProvider).linkDocument(
            checklistId: target!.checklistId!,
            itemId: target.itemId!,
            documentId: row!.documentId!,
            fileName: target.fileName,
          );
      ref.invalidate(clientChecklistsProvider(target.clientId));
      _updateRow(localId, (r) => r.copyWith(checklistNote: () => change.message, checklistFailed: false));
    } on ApiException catch (e) {
      _updateRow(localId, (r) => r.copyWith(checklistNote: () => 'Not filed under ${target!.itemLabel}: ${e.message}', checklistFailed: true));
    }
  }

  static String _titleFromFileName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    return base.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  }

  Future<void> _runOcrPreview(String localId) async {
    _updateRow(localId, (r) => r.copyWith(status: UploadRowStatus.recognizing, error: () => null));
    try {
      final row = state.firstWhere((r) => r.localId == localId);
      final result = await ref.read(documentsApiProvider).ocrPreview(
            uploadId: row.uploadId,
            fileBytes: row.uploadId == null ? row.bytes : null,
            fileName: row.fileName,
            mimeType: row.mimeType,
          );
      _updateRow(
        localId,
        (r) => r.copyWith(
          status: UploadRowStatus.recognized,
          extractedText: () => result.text,
          confidence: () => result.confidence,
          // A type the user already picked while recognition ran wins over the suggestion.
          documentTypeId: () => r.documentTypeId ?? result.suggestedDocumentTypeId,
          memberNumber: result.suggestedMemberNumber ?? r.memberNumber,
          duplicateOf: () => result.duplicateOf,
        ),
      );
      await _autoPickIndex(localId);
    } on ApiException catch (e) {
      _updateRow(
        localId,
        (r) => r.copyWith(status: UploadRowStatus.recognitionFailed, error: () => e.message),
      );
    }
  }

  /// Gives a row the next available record number for its type, skipping
  /// numbers other rows in this batch already hold. The user can change it.
  Future<void> _autoPickIndex(String localId) async {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    if (row == null || row.documentTypeId == null || row.recordIndexId != null) return;
    final typeId = row.documentTypeId!;
    List<RecordIndexRow> available;
    try {
      available = await ref.read(availableRecordIndexesProvider(typeId).future);
    } on ApiException {
      return;
    }
    // Re-read after the await: the row may have changed type, or another row
    // may have taken a number meanwhile.
    final current = state.where((r) => r.localId == localId).firstOrNull;
    if (current == null || current.documentTypeId != typeId || current.recordIndexId != null) return;
    final taken = {for (final r in state) if (r.recordIndexId != null) r.recordIndexId!};
    final next = available.where((i) => !taken.contains(i.id)).firstOrNull;
    if (next != null) _updateRow(localId, (r) => r.copyWith(recordIndexId: () => next.id));
  }

  /// Applies the batch defaults to files already queued. With [overwrite]
  /// false only empty fields are filled.
  void applyDefaults({bool overwrite = false}) {
    final d = ref.read(uploadDefaultsProvider);
    final retyped = <String>[];
    UploadRow apply(UploadRow r) {
      if (r.status == UploadRowStatus.committed) return r;
      final setType = d.documentTypeId != null && (overwrite || r.documentTypeId == null) && r.documentTypeId != d.documentTypeId;
      if (setType) retyped.add(r.localId);
      return r.copyWith(
        folderId: d.folderId != null && (overwrite || r.folderId == null) ? () => d.folderId : null,
        documentTypeId: setType ? () => d.documentTypeId : null,
        recordIndexId: setType ? () => null : null,
        classification: overwrite ? d.classification : null,
        retentionClassId: overwrite
            ? () => d.retentionClassId
            : (d.retentionClassId != null && r.retentionClassId == null ? () => d.retentionClassId : null),
        departmentId: overwrite
            ? () => d.departmentId
            : (d.departmentId != null && r.departmentId == null ? () => d.departmentId : null),
        clientId: overwrite ? () => d.clientId : (d.clientId != null && r.clientId == null ? () => d.clientId : null),
      );
    }

    state = [for (final r in state) apply(r)];
    for (final id in retyped) {
      _autoPickIndex(id);
    }
  }

  void updateField(
    String localId, {
    String? title,
    int? Function()? documentTypeId,
    int? Function()? folderId,
    String? memberNumber,
    String? classification,
    int? Function()? retentionClassId,
    int? Function()? departmentId,
    int? Function()? clientId,
  }) {
    _updateRow(
      localId,
      (r) => r.copyWith(
        title: title,
        documentTypeId: documentTypeId,
        folderId: folderId,
        memberNumber: memberNumber,
        classification: classification,
        retentionClassId: retentionClassId,
        departmentId: departmentId,
        clientId: clientId,
        // An index belongs to exactly one type — changing the type
        // invalidates whatever was picked before.
        recordIndexId: documentTypeId != null ? () => null : null,
      ),
    );
    if (documentTypeId != null) _autoPickIndex(localId);
  }

  /// Sets the row's chosen record index (from GET /available). The screen
  /// is responsible for only offering ids not already picked by another
  /// row in this same queue.
  void setRecordIndex(String localId, int? recordIndexId) {
    _updateRow(localId, (r) => r.copyWith(recordIndexId: () => recordIndexId));
  }

  void addCustomField(String localId, String label, String value) {
    if (label.trim().isEmpty || value.trim().isEmpty) return;
    _updateRow(
      localId,
      (r) => r.copyWith(customFields: [...r.customFields, (label: label.trim(), value: value.trim())]),
    );
  }

  void setAllowDuplicate(String localId, bool value) {
    _updateRow(localId, (r) => r.copyWith(allowDuplicate: value));
  }

  void removeCustomField(String localId, int index) {
    _updateRow(
      localId,
      (r) => r.copyWith(customFields: [for (var i = 0; i < r.customFields.length; i++) if (i != index) r.customFields[i]]),
    );
  }

  void removeRow(String localId) {
    final row = state.where((r) => r.localId == localId).firstOrNull;
    _waiting.remove(localId);
    _cancelTokens.remove(localId)?.cancel();
    if (row?.uploadId != null && row?.status != UploadRowStatus.committed) {
      unawaited(ChunkedUploader(ref.read(apiClientProvider)).abort(row!.uploadId!));
    }
    state = state.where((r) => r.localId != localId).toList(growable: false);
  }

  void _updateRow(String localId, UploadRow Function(UploadRow) update) {
    state = [
      for (final r in state) r.localId == localId ? update(r) : r,
    ];
  }

  /// Commits every row that's ready (recognized, has a type+folder+record
  /// index chosen) via the real registration endpoint. [folders] is used to
  /// derive each row's storage prefix from its chosen repository folder,
  /// unless the batch storage location has an explicit override.
  Future<void> commitAll(List<FolderRow> folders) async {
    for (final row in [...state]) {
      if (!row.isReady) continue; // the screen lists what each skipped file is missing
      await _commitRow(row.localId, folders);
    }
  }

  void clearRegistered() {
    state = state.where((r) => r.status != UploadRowStatus.committed).toList(growable: false);
  }

  Future<void> _commitRow(String localId, List<FolderRow> folders, {bool reuploaded = false}) async {
    if (state.firstWhere((r) => r.localId == localId).uploadId == null && !await _upload(localId)) return;
    _updateRow(localId, (r) => r.copyWith(status: UploadRowStatus.committing, error: () => null));
    final row = state.firstWhere((r) => r.localId == localId);

    final batchStorage = ref.read(uploadBatchStorageProvider);
    final folder = folders.where((f) => f.id == row.folderId).firstOrNull;
    final storagePrefix = batchStorage.prefixOverride ?? (folder != null ? sanitizeStoragePrefix(folder.path) : null);

    try {
      final result = await ref.read(documentsApiProvider).create(
            recordIndexId: row.recordIndexId!,
            title: row.title.isEmpty ? row.fileName : row.title,
            documentTypeId: row.documentTypeId!,
            folderId: row.folderId!,
            departmentId: row.departmentId,
            clientId: row.clientId,
            memberNumber: row.memberNumber.isEmpty ? null : row.memberNumber,
            classification: row.classification,
            retentionClassId: row.retentionClassId,
            storageProviderId: batchStorage.providerId,
            storagePrefix: storagePrefix,
            customFields: row.customFields,
            allowDuplicate: row.allowDuplicate,
            uploadId: row.uploadId,
            fileName: row.fileName,
            mimeType: row.mimeType,
          );
      _updateRow(
        localId,
        (r) => r.copyWith(
          status: UploadRowStatus.committed,
          recordNo: () => result.recordNo,
          documentId: () => result.id,
          uploadId: () => null,
          ocrJobId: () => result.ocrJobId,
          ocrStatus: () => result.ocrJobId == null ? null : 'queued',
        ),
      );
      if (result.ocrJobId != null) _watchOcr();
      if (row.checklist?.itemId != null) await _fileUnderChecklist(localId);
    } on ApiException catch (e) {
      // The staged upload expired (24 h) or was already used: send the file again once.
      final uploadGone = !reuploaded && (e.statusCode == 404 || e.statusCode == 409) && e.message.toLowerCase().contains('upload');
      if (uploadGone) {
        _updateRow(localId, (r) => r.copyWith(uploadId: () => null, uploadSent: 0));
        await _commitRow(localId, folders, reuploaded: true);
        return;
      }
      if (e.statusCode == 409) {
        // Someone else claimed it between selection and commit — the
        // picked id no longer exists in the available pool, so clear it
        // and refresh that list rather than blindly retrying a guess.
        ref.invalidate(availableRecordIndexesProvider(row.documentTypeId!));
        _updateRow(
          localId,
          (r) => r.copyWith(
            status: UploadRowStatus.commitFailed,
            recordIndexId: () => null,
            error: () => 'That record index was just taken — pick another.',
          ),
        );
        return;
      }
      _updateRow(localId, (r) => r.copyWith(status: UploadRowStatus.commitFailed, error: () => e.message));
    }
  }
}

final uploadQueueProvider = NotifierProvider<UploadQueueNotifier, List<UploadRow>>(UploadQueueNotifier.new);
