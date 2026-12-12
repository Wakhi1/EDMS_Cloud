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
    this.classification,
    this.documentTypeId,
    this.retentionClassId,
    this.workflow,
    this.awaitingMe = false,
    this.createdFrom,
    this.createdTo,
    this.fileType,
    this.includeSubfolders = false,
    this.noClient = false,
    this.noDepartment = false,
  });

  /// Filters from a link such as /repository?retention=none or
  /// /repository?clientId=4&label=Client:%20Acme (dashboard drill-downs,
  /// client/department/person pages).
  factory RepositoryFilters.fromQuery(Map<String, String> query) {
    int? id(String key) => int.tryParse(query[key] ?? '');
    String? text(String key) => (query[key] ?? '').isEmpty ? null : query[key];
    final retention = query['retention'];
    return RepositoryFilters(
      folderId: id('folderId'),
      q: query['q'] ?? '',
      status: text('status'),
      retention: retention == 'none' || retention == 'any' ? retention : null,
      clientId: id('clientId'),
      departmentId: id('departmentId'),
      ownerId: id('ownerId'),
      entityLabel: query['label'],
      classification: text('classification'),
      documentTypeId: id('documentTypeId'),
      workflow: text('workflow'),
      awaitingMe: query['awaitingMe'] == '1',
    );
  }

  final int? folderId;
  final String q;
  final String? status;

  /// 'none' = records without a retention class, 'any' = with one.
  final String? retention;

  /// Every record linked to this client / department / owner.
  final int? clientId;
  final int? departmentId;
  final int? ownerId;

  /// How the entity filter reads on screen, e.g. "Client: Acme Ltd".
  final String? entityLabel;

  // Filter panel ----------------------------------------------------------
  final String? classification;
  final int? documentTypeId;
  final int? retentionClassId;

  /// in_progress | approved | rejected | cancelled | none | any
  final String? workflow;

  /// Only records with a workflow step waiting on me.
  final bool awaitingMe;

  /// Registered between these dates (yyyy-MM-dd), inclusive.
  final String? createdFrom;
  final String? createdTo;

  /// pdf | image | word | excel | other
  final String? fileType;

  /// With [folderId]: also records in its subfolders.
  final bool includeSubfolders;

  /// Records with no client / no department.
  final bool noClient;
  final bool noDepartment;

  bool get hasDrillDown => retention != null || clientId != null || departmentId != null || ownerId != null;

  /// How many filter-panel filters are on (for the Filters button badge).
  int get advancedCount => [
    classification != null,
    documentTypeId != null,
    retentionClassId != null || retention != null,
    workflow != null,
    awaitingMe,
    createdFrom != null || createdTo != null,
    fileType != null,
    clientId != null || noClient,
    departmentId != null || noDepartment,
    ownerId != null,
    status != null,
  ].where((on) => on).length;

  /// Worklists (drill-downs, filtered views) show everything, not the first page.
  bool get wantsAll => hasDrillDown || advancedCount > 0;

  RepositoryFilters copyWith({
    int? Function()? folderId,
    String? q,
    String? Function()? status,
    String? Function()? retention,
    int? Function()? clientId,
    int? Function()? departmentId,
    int? Function()? ownerId,
    String? Function()? entityLabel,
    String? Function()? classification,
    int? Function()? documentTypeId,
    int? Function()? retentionClassId,
    String? Function()? workflow,
    bool? awaitingMe,
    String? Function()? createdFrom,
    String? Function()? createdTo,
    String? Function()? fileType,
    bool? includeSubfolders,
    bool? noClient,
    bool? noDepartment,
  }) {
    return RepositoryFilters(
      folderId: folderId != null ? folderId() : this.folderId,
      q: q ?? this.q,
      status: status != null ? status() : this.status,
      retention: retention != null ? retention() : this.retention,
      clientId: clientId != null ? clientId() : this.clientId,
      departmentId: departmentId != null ? departmentId() : this.departmentId,
      ownerId: ownerId != null ? ownerId() : this.ownerId,
      entityLabel: entityLabel != null ? entityLabel() : this.entityLabel,
      classification: classification != null ? classification() : this.classification,
      documentTypeId: documentTypeId != null ? documentTypeId() : this.documentTypeId,
      retentionClassId: retentionClassId != null ? retentionClassId() : this.retentionClassId,
      workflow: workflow != null ? workflow() : this.workflow,
      awaitingMe: awaitingMe ?? this.awaitingMe,
      createdFrom: createdFrom != null ? createdFrom() : this.createdFrom,
      createdTo: createdTo != null ? createdTo() : this.createdTo,
      fileType: fileType != null ? fileType() : this.fileType,
      includeSubfolders: includeSubfolders ?? this.includeSubfolders,
      noClient: noClient ?? this.noClient,
      noDepartment: noDepartment ?? this.noDepartment,
    );
  }

  /// Same folder / search / status, drill-down filters removed.
  RepositoryFilters withoutDrillDown() => RepositoryFilters(folderId: folderId, q: q, status: status, includeSubfolders: includeSubfolders);

  /// Folder and search kept; every filter-panel filter cleared.
  RepositoryFilters withoutFilters() => RepositoryFilters(folderId: folderId, q: q, includeSubfolders: includeSubfolders);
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
    // Drill-downs and filtered views are worklists: show all of them, not the first page.
    limit: filters.wantsAll ? 1000 : null,
    classification: filters.classification,
    documentTypeId: filters.documentTypeId,
    retentionClassId: recycleBin ? null : filters.retentionClassId,
    workflow: filters.workflow,
    awaitingMe: filters.awaitingMe,
    createdFrom: filters.createdFrom,
    createdTo: filters.createdTo,
    fileType: filters.fileType,
    includeSubfolders: filters.includeSubfolders,
    noClient: filters.noClient,
    noDepartment: filters.noDepartment,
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
