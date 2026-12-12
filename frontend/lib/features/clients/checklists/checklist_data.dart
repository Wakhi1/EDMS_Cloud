import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_providers.dart';

/// Dynamic document checklists for clients. Mirrors
/// backend/routes/checklists.routes.js and services/checklist.service.js.

int? _id(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));
String? _s(dynamic v) => v == null || '$v'.isEmpty ? null : '$v';
bool _b(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

/// One document a checklist type asks for.
class ChecklistTypeItem {
  const ChecklistTypeItem({
    required this.id,
    required this.label,
    this.description,
    this.isMandatory = true,
    this.sortOrder = 0,
    this.documentTypeId,
    this.documentTypeName,
  });

  factory ChecklistTypeItem.fromJson(Map<String, dynamic> j) => ChecklistTypeItem(
    id: _id(j['id'])!,
    label: '${j['label']}',
    description: _s(j['description']),
    isMandatory: _b(j['is_mandatory']),
    sortOrder: _id(j['sort_order']) ?? 0,
    documentTypeId: _id(j['document_type_id']),
    documentTypeName: _s(j['document_type_name']),
  );

  final int id;
  final String label;
  final String? description;
  final bool isMandatory;
  final int sortOrder;
  final int? documentTypeId;
  final String? documentTypeName;
}

/// A business / checklist type (Company, Sole Trader, Stokvel, Trust…).
class ChecklistType {
  const ChecklistType({
    required this.id,
    required this.name,
    this.description,
    this.documentTypeId,
    this.documentTypeName,
    this.folderId,
    this.folderPath,
    this.namingPattern = defaultNamingPattern,
    this.sanitizeNames = true,
    this.isActive = true,
    this.itemCount = 0,
    this.mandatoryCount = 0,
    this.clientCount = 0,
    this.items = const [],
  });

  factory ChecklistType.fromJson(Map<String, dynamic> j) {
    final items = (j['items'] as List?)?.whereType<Map<String, dynamic>>().map(ChecklistTypeItem.fromJson).toList() ?? const <ChecklistTypeItem>[];
    return ChecklistType(
      id: _id(j['id'])!,
      name: '${j['name']}',
      description: _s(j['description']),
      documentTypeId: _id(j['document_type_id']),
      documentTypeName: _s(j['document_type_name']),
      folderId: _id(j['folder_id']),
      folderPath: _s(j['folder_path']),
      namingPattern: _s(j['naming_pattern']) ?? defaultNamingPattern,
      sanitizeNames: j['sanitize_names'] == null ? true : _b(j['sanitize_names']),
      isActive: j['is_active'] == null ? true : _b(j['is_active']),
      itemCount: _id(j['item_count']) ?? items.length,
      mandatoryCount: _id(j['mandatory_count']) ?? items.where((i) => i.isMandatory).length,
      clientCount: _id(j['client_count']) ?? 0,
      items: items,
    );
  }

  static const defaultNamingPattern = '{client_name}_{client_code}_{document_type}';

  final int id;
  final String name;
  final String? description;
  final int? documentTypeId;
  final String? documentTypeName;
  final int? folderId;
  final String? folderPath;
  final String namingPattern;
  final bool sanitizeNames;
  final bool isActive;
  final int itemCount;
  final int mandatoryCount;
  final int clientCount;
  final List<ChecklistTypeItem> items;

  /// Uploads need a folder and a repository document type (the type's, or every item's own).
  bool get filingReady => folderId != null && (documentTypeId != null || (items.isNotEmpty && items.every((i) => i.documentTypeId != null)));
}

/// The file uploaded against one checklist item — a normal repository record.
class ChecklistFile {
  const ChecklistFile({
    required this.id,
    required this.documentId,
    required this.storedFilename,
    required this.originalFilename,
    this.recordNo,
    this.documentStatus,
    this.mimeType,
    this.sizeBytes,
    this.versionNo,
    this.uploadedAt,
    this.uploadedByName,
  });

  factory ChecklistFile.fromJson(Map<String, dynamic> j) => ChecklistFile(
    id: _id(j['id'])!,
    documentId: _id(j['document_id'])!,
    storedFilename: '${j['stored_filename']}',
    originalFilename: '${j['original_filename']}',
    recordNo: _s(j['record_no']),
    documentStatus: _s(j['document_status']),
    mimeType: _s(j['mime_type']),
    sizeBytes: _id(j['size_bytes']),
    versionNo: _id(j['version_no']),
    uploadedAt: _s(j['uploaded_at']),
    uploadedByName: _s(j['uploaded_by_name']),
  );

  final int id;
  final int documentId;
  final String storedFilename;
  final String originalFilename;
  final String? recordNo;
  final String? documentStatus;
  final String? mimeType;
  final int? sizeBytes;
  final int? versionNo;
  final String? uploadedAt;
  final String? uploadedByName;

  bool get recordGone => documentStatus == 'archived' || documentStatus == 'disposed';
}

/// One row of a client's checklist.
class ChecklistEntry {
  const ChecklistEntry({
    required this.itemId,
    required this.label,
    required this.isMandatory,
    required this.isAvailable,
    required this.suggestedBasename,
    this.itemNo,
    this.description,
    this.retired = false,
    this.file,
  });

  factory ChecklistEntry.fromJson(Map<String, dynamic> j) => ChecklistEntry(
    itemId: _id(j['item_id'])!,
    itemNo: _id(j['item_no']),
    label: '${j['label']}',
    description: _s(j['description']),
    isMandatory: _b(j['is_mandatory']),
    retired: _b(j['retired']),
    isAvailable: _b(j['is_available']),
    suggestedBasename: _s(j['suggested_basename']) ?? '${j['label']}',
    file: j['file'] is Map<String, dynamic> ? ChecklistFile.fromJson(j['file'] as Map<String, dynamic>) : null,
  );

  final int itemId;
  final int? itemNo;
  final String label;
  final String? description;
  final bool isMandatory;
  final bool retired;
  final bool isAvailable;
  final String suggestedBasename;
  final ChecklistFile? file;
}

class ChecklistCounters {
  const ChecklistCounters({
    this.mandatoryTotal = 0,
    this.mandatoryAvailable = 0,
    this.optionalTotal = 0,
    this.optionalAvailable = 0,
    this.total = 0,
    this.available = 0,
  });

  factory ChecklistCounters.fromJson(Map<String, dynamic>? j) => ChecklistCounters(
    mandatoryTotal: _id(j?['mandatory_total']) ?? 0,
    mandatoryAvailable: _id(j?['mandatory_available']) ?? 0,
    optionalTotal: _id(j?['optional_total']) ?? 0,
    optionalAvailable: _id(j?['optional_available']) ?? 0,
    total: _id(j?['total']) ?? 0,
    available: _id(j?['available']) ?? 0,
  );

  /// Worked out from the rows themselves, so the header always agrees with the list.
  factory ChecklistCounters.of(List<ChecklistEntry> entries) {
    final live = entries.where((e) => !e.retired);
    final mandatory = live.where((e) => e.isMandatory);
    final optional = live.where((e) => !e.isMandatory);
    return ChecklistCounters(
      mandatoryTotal: mandatory.length,
      mandatoryAvailable: mandatory.where((e) => e.isAvailable).length,
      optionalTotal: optional.length,
      optionalAvailable: optional.where((e) => e.isAvailable).length,
      total: live.length,
      available: live.where((e) => e.isAvailable).length,
    );
  }

  final int mandatoryTotal;
  final int mandatoryAvailable;
  final int optionalTotal;
  final int optionalAvailable;
  final int total;
  final int available;

  bool get allMandatoryAvailable => mandatoryAvailable >= mandatoryTotal;
  double get fraction => total == 0 ? 0 : available / total;
}

/// A checklist of one type opened for one client.
class ClientChecklist {
  const ClientChecklist({
    required this.id,
    required this.clientId,
    required this.clientName,
    this.clientCode,
    required this.type,
    this.entries = const [],
    this.counters = const ChecklistCounters(),
    this.filingReady = true,
    this.createdAt,
  });

  factory ClientChecklist.fromJson(Map<String, dynamic> j) {
    final client = (j['client'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final typeJson = (j['checklist_type'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final entries = (j['items'] as List?)?.whereType<Map<String, dynamic>>().map(ChecklistEntry.fromJson).toList() ?? const <ChecklistEntry>[];
    return ClientChecklist(
      id: _id(j['id'])!,
      clientId: _id(client['id']) ?? 0,
      clientName: '${client['name'] ?? ''}',
      clientCode: _s(client['client_code']),
      type: ChecklistType.fromJson({'id': typeJson['id'] ?? 0, ...typeJson}),
      entries: entries,
      counters: entries.isEmpty ? ChecklistCounters.fromJson((j['counters'] as Map?)?.cast<String, dynamic>()) : ChecklistCounters.of(entries),
      filingReady: typeJson['filing_ready'] == null ? true : _b(typeJson['filing_ready']),
      createdAt: _s(j['created_at']),
    );
  }

  final int id;
  final int clientId;
  final String clientName;
  final String? clientCode;
  final ChecklistType type;
  final List<ChecklistEntry> entries;
  final ChecklistCounters counters;
  final bool filingReady;
  final String? createdAt;
}

/// The result of an upload / rename / remove: what happened plus the whole checklist, refreshed.
typedef ChecklistChange = ({String message, ClientChecklist checklist});

class ChecklistsApi {
  ChecklistsApi(this._client);

  final ApiClient _client;

  // ── Types ────────────────────────────────────────────────────────

  Future<List<ChecklistType>> listTypes({bool includeInactive = false}) async {
    final r = await _client.get('/api/checklists/types', queryParameters: {if (includeInactive) 'all': '1'});
    return _client.unwrapList(r, ChecklistType.fromJson);
  }

  Future<ChecklistType> getType(int id) async {
    final r = await _client.get('/api/checklists/types/$id');
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> createType(Map<String, dynamic> fields) async {
    final r = await _client.post('/api/checklists/types', data: fields);
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> updateType(int id, Map<String, dynamic> fields) async {
    final r = await _client.put('/api/checklists/types/$id', data: fields);
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> duplicateType(int id, String name) async {
    final r = await _client.post('/api/checklists/types/$id/duplicate', data: {'name': name});
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  /// Returns the server's message (deleted, or deactivated because clients use it).
  Future<String> deleteType(int id) async {
    final r = await _client.delete('/api/checklists/types/$id');
    final message = (r.data is Map ? (r.data as Map)['message'] as String? : null) ?? 'Checklist type deleted';
    _client.unwrap(r, (_) => null);
    return message;
  }

  Future<ChecklistType> addItem(int typeId, Map<String, dynamic> fields) async {
    final r = await _client.post('/api/checklists/types/$typeId/items', data: fields);
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> updateItem(int typeId, int itemId, Map<String, dynamic> fields) async {
    final r = await _client.put('/api/checklists/types/$typeId/items/$itemId', data: fields);
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> deleteItem(int typeId, int itemId) async {
    final r = await _client.delete('/api/checklists/types/$typeId/items/$itemId');
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  Future<ChecklistType> reorderItems(int typeId, List<int> itemIds) async {
    final r = await _client.put('/api/checklists/types/$typeId/items/order', data: {'itemIds': itemIds});
    return _client.unwrap(r, (d) => ChecklistType.fromJson(d as Map<String, dynamic>));
  }

  // ── Client checklists ────────────────────────────────────────────

  Future<List<ClientChecklist>> forClient(int clientId) async {
    final r = await _client.get('/api/checklists/client/$clientId');
    return _client.unwrapList(r, ClientChecklist.fromJson);
  }

  /// The client's one checklist, with every item (opened from its client type if needed); null if the type has none.
  Future<ClientChecklist?> primary(int clientId) async {
    final r = await _client.get('/api/checklists/client/$clientId/primary');
    return _client.unwrap(r, (d) => d is Map<String, dynamic> ? ClientChecklist.fromJson(d) : null);
  }

  Future<ClientChecklist> open(int clientId, int checklistTypeId) async {
    final r = await _client.post('/api/checklists/client/$clientId', data: {'checklistTypeId': checklistTypeId});
    return _client.unwrap(r, (d) => ClientChecklist.fromJson(d as Map<String, dynamic>));
  }

  Future<ClientChecklist> get(int checklistId) async {
    final r = await _client.get('/api/checklists/$checklistId');
    return _client.unwrap(r, (d) => ClientChecklist.fromJson(d as Map<String, dynamic>));
  }

  Future<void> remove(int checklistId) async {
    final r = await _client.delete('/api/checklists/$checklistId');
    _client.unwrap(r, (_) => null);
  }

  ChecklistChange _change(Response<dynamic> r) {
    final message = (r.data is Map ? (r.data as Map)['message'] as String? : null) ?? 'Saved';
    return _client.unwrap(r, (d) => (message: message, checklist: ClientChecklist.fromJson((d as Map)['checklist'] as Map<String, dynamic>)));
  }

  /// Uploads or replaces an item's file. [fileName] overrides the standard name (extension is kept from the file).
  Future<ChecklistChange> uploadFile({
    required int checklistId,
    required int itemId,
    required List<int> bytes,
    required String originalName,
    required String mimeType,
    String? fileName,
    bool? sanitize,
    bool allowDuplicate = false,
  }) async {
    final form = FormData.fromMap({
      if (fileName != null && fileName.trim().isNotEmpty) 'fileName': fileName.trim(),
      if (sanitize != null) 'sanitize': '$sanitize',
      if (allowDuplicate) 'allowDuplicate': 'true',
      'file': MultipartFile.fromBytes(bytes, filename: originalName, contentType: DioMediaType.parse(mimeType)),
    });
    return _change(await _client.post('/api/checklists/$checklistId/items/$itemId/file', data: form));
  }

  /// Files a record that is already in the repository under an item (links it to the client).
  Future<ChecklistChange> linkDocument({required int checklistId, required int itemId, required int documentId, String? fileName}) async {
    return _change(
      await _client.post(
        '/api/checklists/$checklistId/items/$itemId/link',
        data: {'documentId': documentId, if (fileName != null && fileName.trim().isNotEmpty) 'fileName': fileName.trim()},
      ),
    );
  }

  Future<ChecklistChange> renameFile({required int checklistId, required int itemId, required String fileName, bool? sanitize}) async {
    return _change(await _client.put('/api/checklists/$checklistId/items/$itemId/file', data: {'fileName': fileName, 'sanitize': ?sanitize}));
  }

  Future<ChecklistChange> removeFile({required int checklistId, required int itemId, bool archiveRecord = true}) async {
    return _change(await _client.delete('/api/checklists/$checklistId/items/$itemId/file${archiveRecord ? '?archiveRecord=1' : ''}'));
  }
}

final checklistsApiProvider = Provider<ChecklistsApi>((ref) => ChecklistsApi(ref.watch(apiClientProvider)));

final checklistTypesProvider = FutureProvider.autoDispose<List<ChecklistType>>((ref) => ref.watch(checklistsApiProvider).listTypes(includeInactive: true));

final clientChecklistsProvider = FutureProvider.autoDispose.family<List<ClientChecklist>, int>(
  (ref, clientId) => ref.watch(checklistsApiProvider).forClient(clientId),
);

/// The client's one checklist with all its items, for the client panel.
final clientPrimaryChecklistProvider = FutureProvider.autoDispose.family<ClientChecklist?, int>(
  (ref, clientId) => ref.watch(checklistsApiProvider).primary(clientId),
);
