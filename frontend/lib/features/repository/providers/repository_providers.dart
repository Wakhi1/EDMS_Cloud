import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/models/document_record.dart';
import '../../../core/models/document_type_row.dart';
import '../../../core/models/folder_row.dart';

final foldersProvider = FutureProvider.autoDispose<List<FolderRow>>((ref) {
  return ref.watch(foldersApiProvider).list();
});

/// Shared lookup, also used by Smart Upload's type dropdown/suggestions.
final documentTypesProvider = FutureProvider.autoDispose<List<DocumentTypeRow>>((ref) {
  return ref.watch(documentTypesApiProvider).list();
});

class RepositoryFilters {
  const RepositoryFilters({
    this.folderId,
    this.q = '',
    this.status,
    this.retention,
    this.clientId,
    this.departmentId,
    this.ownerId,
    this.entityLabel,
  });

  /// Filters from a link such as /repository?retention=none or
  /// /repository?clientId=4&label=Client:%20Acme (dashboard drill-downs,
  /// client/department/person pages).
  factory RepositoryFilters.fromQuery(Map<String, String> query) {
    int? id(String key) => int.tryParse(query[key] ?? '');
    final retention = query['retention'];
    final status = query['status'];
    return RepositoryFilters(
      folderId: id('folderId'),
      q: query['q'] ?? '',
      status: status == null || status.isEmpty ? null : status,
      retention: retention == 'none' || retention == 'any' ? retention : null,
      clientId: id('clientId'),
      departmentId: id('departmentId'),
      ownerId: id('ownerId'),
      entityLabel: query['label'],
    );
  }

  final int? folderId;
  final String q;
  final String? status;

  /// 'none' = records without a retention class.
  final String? retention;

  /// Every record linked to this client / department / owner.
  final int? clientId;
  final int? departmentId;
  final int? ownerId;

  /// How the entity filter reads on screen, e.g. "Client: Acme Ltd".
  final String? entityLabel;

  bool get hasDrillDown => retention != null || clientId != null || departmentId != null || ownerId != null;

  RepositoryFilters copyWith({int? Function()? folderId, String? q, String? Function()? status}) {
    return RepositoryFilters(
      folderId: folderId != null ? folderId() : this.folderId,
      q: q ?? this.q,
      status: status != null ? status() : this.status,
      retention: retention,
      clientId: clientId,
      departmentId: departmentId,
      ownerId: ownerId,
      entityLabel: entityLabel,
    );
  }

  /// Same folder / search / status, drill-down filters removed.
  RepositoryFilters withoutDrillDown() => RepositoryFilters(folderId: folderId, q: q, status: status);
}

final repositoryFiltersProvider = StateProvider<RepositoryFilters>((ref) => const RepositoryFilters());

/// Recycle bin is a separate on/off switch from [RepositoryFilters.status]
/// rather than reusing that field directly — archived records should never
/// silently show up just because a status filter happens to get set to
/// "archived" some other way, and turning the bin off should restore
/// whatever status filter (if any) was already selected.
final repositoryRecycleBinProvider = StateProvider<bool>((ref) => false);

final repositoryDocumentsProvider = FutureProvider.autoDispose<List<DocumentRecord>>((ref) {
  final filters = ref.watch(repositoryFiltersProvider);
  final recycleBin = ref.watch(repositoryRecycleBinProvider);
  return ref.watch(documentsApiProvider).search(
    q: filters.q,
    folderId: filters.folderId,
    status: recycleBin ? 'archived' : filters.status,
    retention: recycleBin ? null : filters.retention,
    clientId: filters.clientId,
    departmentId: filters.departmentId,
    ownerId: filters.ownerId,
    // Drill-downs are worklists: show all of them, not the first page.
    limit: filters.hasDrillDown ? 1000 : null,
  );
});

/// The focused record (last clicked) — what the details panel describes.
final selectedDocumentProvider = StateProvider<DocumentRecord?>((ref) => null);

/// Multi-selection (document ids), Windows Explorer style: click, Ctrl+click,
/// Shift+click, Ctrl+A. Always contains the focused record when non-empty.
final repositorySelectionProvider = StateProvider<Set<int>>((ref) => <int>{});

/// Where a Shift+click range starts (document id).
final repositorySelectionAnchorProvider = StateProvider<int?>((ref) => null);

/// Details panel shown as an overlay on narrower windows (toggled by the ⓘ button / Alt+Enter).
final repositoryDetailsOverlayProvider = StateProvider<bool>((ref) => false);

enum RepositoryViewMode { list, table, grid }

final repositoryViewModeProvider = StateProvider<RepositoryViewMode>((ref) => RepositoryViewMode.table);

enum RepositorySortColumn { recordNo, title, type, status, pages, registered }

/// Client-side sort for the loaded page of records; null column = server order.
final repositorySortProvider = StateProvider<({RepositorySortColumn? column, bool ascending})>((ref) => (column: null, ascending: true));

/// Manual override for the properties panel, independent of the width
/// breakpoint that decides whether it's offered at all.
final repositoryDetailsCollapsedProvider = StateProvider<bool>((ref) => false);
