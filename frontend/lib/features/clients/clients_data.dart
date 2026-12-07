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
  });

  factory ClientRow.fromJson(Map<String, dynamic> j) {
    int? id(String k) => j[k] == null ? null : (j[k] is num ? (j[k] as num).toInt() : int.tryParse('${j[k]}'));
    String? s(String k) => j[k] == null || '${j[k]}'.isEmpty ? null : '${j[k]}';
    return ClientRow(
      id: id('id')!,
      name: '${j['name']}',
      clientCode: s('client_code'),
      clientType: s('client_type') ?? 'organisation',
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
    );
  }

  final int id;
  final String name;
  final String? clientCode;
  final String clientType;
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

  Future<int> create(Map<String, dynamic> fields) async {
    final r = await _client.post('/api/clients', data: fields);
    return _client.unwrap(r, (d) => ((d as Map)['id'] as num).toInt());
  }

  Future<void> update(int id, Map<String, dynamic> fields) async {
    final r = await _client.put('/api/clients/$id', data: fields);
    _client.unwrap(r, (_) => null);
  }

  Future<int> delete(int id) async {
    final r = await _client.delete('/api/clients/$id');
    return _client.unwrap(r, (d) => ((d as Map?)?['unlinked'] as num?)?.toInt() ?? 0);
  }
}

final clientsApiProvider = Provider<ClientsApi>((ref) => ClientsApi(ref.watch(apiClientProvider)));

final clientsListProvider = FutureProvider.autoDispose<List<ClientRow>>((ref) => ref.watch(clientsApiProvider).list());
