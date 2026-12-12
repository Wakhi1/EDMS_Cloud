import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';

/// A client (CRM): an organisation or person the company keeps records for.
/// Mirrors backend/routes/clients.routes.js.
class ClientRow {
  const ClientRow({
    required this.id,
    required this.name,
    this.clientCode,
    this.clientType = 'organisation',
    this.clientTypeId,
    this.clientTypeName,
    this.sharedIdentifierCount = 0,
    this.contactPerson,
    this.email,
    this.phone,
    this.address,
    this.industry,
    this.status = 'active',
    this.departmentId,
    this.departmentName,
    this.accountManagerId,
    this.accountManagerName,
    this.notes,
    this.documentCount = 0,
    this.lastActivityAt,
    this.createdAt,
    this.createdByName,
    this.checklistCount = 0,
    this.checklistItems = 0,
    this.checklistAvailable = 0,
    this.checklistMandatory = 0,
    this.checklistMandatoryAvailable = 0,
  });

  factory ClientRow.fromJson(Map<String, dynamic> j) {
    int? id(String k) => j[k] == null ? null : (j[k] is num ? (j[k] as num).toInt() : int.tryParse('${j[k]}'));
    String? s(String k) => j[k] == null || '${j[k]}'.isEmpty ? null : '${j[k]}';
    return ClientRow(
      id: id('id')!,
      name: '${j['name']}',
      clientCode: s('client_code'),
      clientType: s('client_type') ?? 'organisation',
      clientTypeId: id('client_type_id'),
      clientTypeName: s('client_type_name'),
      sharedIdentifierCount: id('shared_identifier_count') ?? 0,
      contactPerson: s('contact_person'),
      email: s('email'),
      phone: s('phone'),
      address: s('address'),
      industry: s('industry'),
      status: s('status') ?? 'active',
      departmentId: id('department_id'),
      departmentName: s('department_name'),
      accountManagerId: id('account_manager_id'),
      accountManagerName: s('account_manager_name'),
      notes: s('notes'),
      documentCount: id('document_count') ?? 0,
      lastActivityAt: s('last_activity_at'),
      createdAt: s('created_at'),
      createdByName: s('created_by_name'),
      checklistCount: id('checklist_count') ?? 0,
      checklistItems: id('checklist_items') ?? 0,
      checklistAvailable: id('checklist_available') ?? 0,
      checklistMandatory: id('checklist_mandatory') ?? 0,
      checklistMandatoryAvailable: id('checklist_mandatory_available') ?? 0,
    );
  }

  final String? createdByName;

  /// KYC / document checklists opened for this client, and their items.
  final int checklistCount;
  final int checklistItems;
  final int checklistAvailable;
  final int checklistMandatory;
  final int checklistMandatoryAvailable;

  /// Share of mandatory documents received (0–1); 1 when nothing is mandatory.
  double get kycProgress => checklistMandatory == 0 ? (checklistCount == 0 ? 0 : 1) : checklistMandatoryAvailable / checklistMandatory;

  /// 'none' (no checklist) · 'not_started' · 'in_progress' · 'complete'.
  String get kycState {
    if (checklistCount == 0) return 'none';
    if (checklistMandatoryAvailable >= checklistMandatory) return 'complete';
    if (checklistAvailable == 0) return 'not_started';
    return 'in_progress';
  }

  final int id;
  final String name;
  final String? clientCode;

  /// Category: 'individual' or 'organisation' (from the client type).
  final String clientType;
  final int? clientTypeId;

  /// Company-defined kind: Individual, Company, Church, Agent, …
  final String? clientTypeName;

  /// How many of this client's identifiers another client also has — a possible duplicate / fraud flag.
  final int sharedIdentifierCount;
  final String? contactPerson;
  final String? email;
  final String? phone;
  final String? address;
  final String? industry;
  final String status;
  final int? departmentId;
  final String? departmentName;
  final int? accountManagerId;
  final String? accountManagerName;
  final String? notes;
  final int documentCount;
  final String? lastActivityAt;
  final String? createdAt;

  String get displayName => clientCode == null ? name : '$name ($clientCode)';
}

class ClientsApi {
  ClientsApi(this._client);

  final ApiClient _client;

  Future<List<ClientRow>> list() async {
    final r = await _client.get('/api/clients');
    return _client.unwrapList(r, ClientRow.fromJson);
  }

  /// Returns the new id and identifiers other clients also hold (saved, but flagged).
  Future<({int id, List<Map<String, dynamic>> warnings, List<String> checklistsOpened})> create(Map<String, dynamic> fields) async {
    final r = await _client.post('/api/clients', data: fields);
    return _client.unwrap(r, (d) {
      final m = d as Map;
      return (
        id: (m['id'] as num).toInt(),
        warnings: _warnings(m['warnings']),
        checklistsOpened: [for (final n in (m['checklistsOpened'] as List? ?? const [])) '$n'],
      );
    });
  }

  Future<List<Map<String, dynamic>>> update(int id, Map<String, dynamic> fields) async {
    final r = await _client.put('/api/clients/$id', data: fields);
    return _client.unwrap(r, (d) => _warnings(d is Map ? d['warnings'] : null));
  }

  static List<Map<String, dynamic>> _warnings(Object? v) => (v as List? ?? const []).whereType<Map<String, dynamic>>().toList();

  /// GET /api/clients/:id — with identifiers (each with the other clients sharing its value).
  Future<Map<String, dynamic>> get(int id) async {
    final r = await _client.get('/api/clients/$id', offline: false);
    return _client.unwrap(r, (d) => d as Map<String, dynamic>);
  }

  /// Other clients already holding these identifier values.
  Future<List<Map<String, dynamic>>> checkIdentifiers(List<({int identifierTypeId, String value})> identifiers, {int? excludeClientId}) async {
    final r = await _client.post(
      '/api/clients/identifier-check',
      data: {
        'identifiers': [
          for (final i in identifiers) {'identifierTypeId': i.identifierTypeId, 'value': i.value},
        ],
        'excludeClientId': ?excludeClientId,
      },
    );
    return _client.unwrap(r, (d) => (d as List).whereType<Map<String, dynamic>>().toList());
  }

  Future<Map<String, dynamic>> config() async {
    final r = await _client.get('/api/clients/config');
    return _client.unwrap(r, (d) => d as Map<String, dynamic>);
  }

  Future<void> saveClientType(int? id, Map<String, dynamic> fields) async {
    final r = id == null ? await _client.post('/api/clients/config/types', data: fields) : await _client.put('/api/clients/config/types/$id', data: fields);
    _client.unwrap(r, (_) => null);
  }

  Future<void> deleteClientType(int id) async {
    _client.unwrap(await _client.delete('/api/clients/config/types/$id'), (_) => null);
  }

  Future<void> saveIdentifierType(int? id, Map<String, dynamic> fields) async {
    final r = id == null
        ? await _client.post('/api/clients/config/identifier-types', data: fields)
        : await _client.put('/api/clients/config/identifier-types/$id', data: fields);
    _client.unwrap(r, (_) => null);
  }

  Future<void> deleteIdentifierType(int id) async {
    _client.unwrap(await _client.delete('/api/clients/config/identifier-types/$id'), (_) => null);
  }

  Future<int> delete(int id) async {
    final r = await _client.delete('/api/clients/$id');
    return _client.unwrap(r, (d) => ((d as Map?)?['unlinked'] as num?)?.toInt() ?? 0);
  }
}

final clientsApiProvider = Provider<ClientsApi>((ref) => ClientsApi(ref.watch(apiClientProvider)));

final clientsListProvider = FutureProvider.autoDispose<List<ClientRow>>((ref) => ref.watch(clientsApiProvider).list());
