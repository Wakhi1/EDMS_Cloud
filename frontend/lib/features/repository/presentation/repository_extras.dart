import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/models/document_record.dart';
import '../../../core/models/workflow_row.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../clients/clients_data.dart';
import '../../departments/providers/departments_providers.dart';
import '../../retention/providers/retention_providers.dart';
import '../providers/repository_providers.dart';

// Repository additions: bulk classification, bulk routing into a workflow,
// the workflow-stage badge and the filter panel.

const kClassifications = <(String, String)>[
  ('public', 'Public'),
  ('internal', 'Internal'),
  ('restricted', 'Restricted'),
  ('confidential', 'Confidential'),
];

void _refreshAfterBulk(WidgetRef ref) {
  ref.invalidate(repositoryDocumentsProvider);
  ref.read(repositorySelectionProvider.notifier).state = <int>{};
  ref.read(selectedDocumentProvider.notifier).state = null;
}

Future<void> _report(BuildContext context, String done, int ok, List<String> skipped, {String skippedWhy = 'no edit access'}) async {
  if (!context.mounted) return;
  if (skipped.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$ok record${ok == 1 ? '' : 's'} $done.')));
  } else {
    await ResultDialog.showError(context, '$ok $done. Skipped ($skippedWhy):\n${skipped.take(12).join('\n')}${skipped.length > 12 ? '\n…and ${skipped.length - 12} more' : ''}');
  }
}

/// "Change classification…" for one or many records, in one request.
Future<void> pickClassification(BuildContext context, WidgetRef ref, List<DocumentRecord> docs) async {
  if (docs.isEmpty) return;
  final current = docs.map((d) => d.classification).toSet();
  final picked = await showDialog<String>(
    context: context,
    builder: (context) {
      final tokens = context.tokens;
      return SimpleDialog(
        title: Text(docs.length == 1 ? 'Classification of ${docs.first.recordNo}' : 'Classification for ${docs.length} records'),
        children: [
          for (final (value, label) in kClassifications)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(value),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.shieldCheck, size: 16, color: tokens.ink2),
                  const SizedBox(width: 10),
                  Expanded(child: Text(label)),
                  if (current.length == 1 && current.first == value) Icon(PhosphorIconsRegular.check, size: 15, color: tokens.accD),
                ],
              ),
            ),
        ],
      );
    },
  );
  if (picked == null || !context.mounted) return;
  try {
    final r = await ref.read(documentsApiProvider).setClassification([for (final d in docs) d.id], picked);
    _refreshAfterBulk(ref);
    if (context.mounted) await _report(context, 'set to $picked', r.updated, r.skipped);
  } on ApiException catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }
}

/// "Route to workflow…" — starts a workflow on every selected record
/// straight from the repository, without opening them.
Future<void> routeToWorkflow(BuildContext context, WidgetRef ref, List<DocumentRecord> docs) async {
  if (docs.isEmpty) return;
  List<WorkflowRow> workflows;
  try {
    workflows = (await ref.read(workflowApiProvider).list()).where((w) => w.isActive && w.steps.isNotEmpty).toList();
  } on ApiException catch (e) {
    if (context.mounted) await ResultDialog.showError(context, e.message);
    return;
  }
  if (!context.mounted) return;
  if (workflows.isEmpty) {
    await ResultDialog.showError(context, 'No active workflows with steps. Create one in the Workflow Designer first.');
    return;
  }
  final alreadyRunning = docs.where((d) => d.inWorkflow).length;
  final picked = await showDialog<WorkflowRow>(
    context: context,
    builder: (context) {
      final tokens = context.tokens;
      return AlertDialog(
        title: Text(docs.length == 1 ? 'Route ${docs.first.recordNo} to…' : 'Route ${docs.length} records to…'),
        contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (alreadyRunning > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    '$alreadyRunning of these ${alreadyRunning == 1 ? 'is' : 'are'} already in a workflow and will be skipped.',
                    style: TextStyle(fontSize: 12, color: tokens.warn),
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final w in workflows)
                      InkWell(
                        onTap: () => Navigator.of(context).pop(w),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          child: Row(
                            children: [
                              Icon(PhosphorIconsRegular.flowArrow, size: 17, color: tokens.accD),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(w.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                    Text(
                                      [for (final s in w.steps) s.stepName].join(' → '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11.5, color: tokens.ink3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))],
      );
    },
  );
  if (picked == null || !context.mounted) return;
  try {
    final r = await ref.read(workflowApiProvider).startBulk(workflowId: picked.id, documentIds: [for (final d in docs) d.id]);
    _refreshAfterBulk(ref);
    if (context.mounted) await _report(context, 'routed to "${picked.name}"', r.started, r.skipped, skippedWhy: 'see reasons');
  } on ApiException catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }
}

String _when(String? iso) {
  final t = DateTime.tryParse(iso ?? '')?.toLocal();
  return t == null ? '' : DateFormat('d MMM yyyy HH:mm').format(t);
}

/// Where a record is in its workflow: "Step 2/3" while running (tooltip has
/// the workflow, step and who it's waiting on), or how the last run ended.
class WorkflowStageBadge extends StatelessWidget {
  const WorkflowStageBadge({super.key, required this.doc, this.showDone = false});

  final DocumentRecord doc;

  /// Also show finished runs (approved / rejected / cancelled).
  final bool showDone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final status = doc.workflowStatus;
    if (status == null || (!showDone && status != 'in_progress')) return const SizedBox.shrink();
    final running = status == 'in_progress';
    final color = switch (status) {
      'in_progress' => tokens.info,
      'approved' => tokens.ok,
      'rejected' => tokens.bad,
      _ => tokens.ink3,
    };
    final label = running
        ? (doc.workflowStepOrder != null && (doc.workflowStepCount ?? 0) > 0 ? 'Step ${doc.workflowStepOrder}/${doc.workflowStepCount}' : 'In workflow')
        : 'WF ${status.replaceAll('_', ' ')}';
    final tip = [
      'Workflow: ${doc.workflowName ?? '—'}',
      if (running) doc.workflowStageLabel ?? 'In progress' else 'Finished: ${status.replaceAll('_', ' ')}${doc.workflowCompletedAt != null ? ' on ${_when(doc.workflowCompletedAt)}' : ''}',
      if (running && doc.workflowWaitingOn != null) 'Waiting on: ${doc.workflowWaitingOn}',
      if (doc.workflowStartedAt != null) 'Started ${_when(doc.workflowStartedAt)}',
    ].join('\n');
    return Tooltip(
      message: tip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), border: Border.all(color: color.withValues(alpha: 0.45))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(PhosphorIconsBold.flowArrow, size: 10, color: color),
            const SizedBox(width: 3),
            Flexible(
              child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The details-pane block for a record's workflow (null when never routed).
List<(String, String)> workflowDetails(DocumentRecord doc) {
  final status = doc.workflowStatus;
  if (status == null) return const [];
  return [
    ('Workflow', doc.workflowName ?? '—'),
    if (status == 'in_progress') ('Stage', doc.workflowStageLabel ?? 'In progress') else ('Outcome', status.replaceAll('_', ' ')),
    if (status == 'in_progress' && doc.workflowWaitingOn != null) ('Waiting on', doc.workflowWaitingOn!),
    if (doc.workflowStartedAt != null) ('Routed', _when(doc.workflowStartedAt)),
    if (status != 'in_progress' && doc.workflowCompletedAt != null) ('Finished', _when(doc.workflowCompletedAt)),
  ];
}

/// Filter panel: every filter the repository supports, applied together.
/// Results are always limited to what the user's role and data scope (own /
/// department / company) and record-level permissions allow — the server
/// applies those before any filter.
class RepositoryFilterDialog extends ConsumerStatefulWidget {
  const RepositoryFilterDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(context: context, builder: (_) => const RepositoryFilterDialog());

  @override
  ConsumerState<RepositoryFilterDialog> createState() => _RepositoryFilterDialogState();
}

class _RepositoryFilterDialogState extends ConsumerState<RepositoryFilterDialog> {
  late RepositoryFilters _f = ref.read(repositoryFiltersProvider);
  static final _ymd = DateFormat('yyyy-MM-dd');

  Future<List<ClientRow>> _clients() async {
    if (!ref.read(accessProvider).can('clients')) return const [];
    try {
      return await ref.read(clientsApiProvider).list();
    } catch (_) {
      return const [];
    }
  }

  late final Future<List<ClientRow>> _clientsFuture = _clients();
  late final Future<List<WorkflowRow>> _workflowsFuture = ref.read(workflowApiProvider).list().catchError((_) => <WorkflowRow>[]);

  Widget _select<T>(String label, T? value, List<(T?, String)> items, ValueChanged<T?> onChanged) {
    final hasValue = items.any((i) => i.$1 == value);
    return DropdownButtonFormField<T?>(
      key: ValueKey('$label/$value/${items.length}'),
      initialValue: hasValue ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [for (final (v, text) in items) DropdownMenuItem<T?>(value: v, child: Text(text, overflow: TextOverflow.ellipsis))],
      onChanged: onChanged,
    );
  }

  Future<void> _pickDate(bool from) async {
    final initial = DateTime.tryParse((from ? _f.createdFrom : _f.createdTo) ?? '') ?? DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime.now().add(const Duration(days: 1)));
    if (picked == null) return;
    setState(() => _f = from ? _f.copyWith(createdFrom: () => _ymd.format(picked)) : _f.copyWith(createdTo: () => _ymd.format(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final types = ref.watch(documentTypesProvider).valueOrNull ?? const [];
    final departments = ref.watch(departmentsListProvider).valueOrNull ?? const [];
    final retentionClasses = ref.watch(retentionClassesProvider).valueOrNull ?? const [];
    Widget pair(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);

    return AlertDialog(
      title: const Text('Filter records'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Only records your role, data scope and record permissions allow are ever listed.',
                style: TextStyle(fontSize: 11.5, color: tokens.ink3),
              ),
              const SizedBox(height: 12),
              pair(
                _select<int>('Document type', _f.documentTypeId, [(null, 'Any type'), for (final t in types) (t.id, t.name)],
                    (v) => setState(() => _f = _f.copyWith(documentTypeId: () => v))),
                _select<String>('Status', _f.status, const [
                  (null, 'Any status'),
                  ('draft', 'Draft'),
                  ('pending_approval', 'Pending approval'),
                  ('approved', 'Approved'),
                  ('rejected', 'Rejected'),
                  ('declared_final', 'Declared final'),
                ], (v) => setState(() => _f = _f.copyWith(status: () => v))),
              ),
              const SizedBox(height: 12),
              pair(
                _select<String>('Classification', _f.classification, [(null, 'Any classification'), for (final c in kClassifications) (c.$1, c.$2)],
                    (v) => setState(() => _f = _f.copyWith(classification: () => v))),
                _select<String>('File type', _f.fileType, const [
                  (null, 'Any file type'),
                  ('pdf', 'PDF'),
                  ('image', 'Images'),
                  ('word', 'Word / RTF'),
                  ('excel', 'Excel / CSV'),
                  ('other', 'Other'),
                ], (v) => setState(() => _f = _f.copyWith(fileType: () => v))),
              ),
              const SizedBox(height: 12),
              pair(
                _select<int>(
                  'Department',
                  _f.noDepartment ? -1 : _f.departmentId,
                  [(null, 'Any department'), (-1, 'No department'), for (final d in departments) (d.id, d.name)],
                  (v) => setState(() => _f = _f.copyWith(noDepartment: v == -1, departmentId: () => v == -1 ? null : v, entityLabel: () => null)),
                ),
                FutureBuilder<List<ClientRow>>(
                  future: _clientsFuture,
                  builder: (context, snap) {
                    final clients = [...(snap.data ?? const <ClientRow>[])]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                    return _select<int>(
                      'Client',
                      _f.noClient ? -1 : _f.clientId,
                      [(null, 'Any client'), (-1, 'No client'), for (final c in clients) (c.id, c.displayName)],
                      (v) => setState(() => _f = _f.copyWith(noClient: v == -1, clientId: () => v == -1 ? null : v, entityLabel: () => null)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              pair(
                _select<int>(
                  'Retention class',
                  _f.retention == 'none' ? -1 : (_f.retention == 'any' ? -2 : _f.retentionClassId),
                  [(null, 'Any'), (-2, 'Has a retention class'), (-1, 'No retention class'), for (final c in retentionClasses) (c.id, '${c.code} · ${c.name}')],
                  (v) => setState(() => _f = _f.copyWith(
                    retention: () => v == -1 ? 'none' : (v == -2 ? 'any' : null),
                    retentionClassId: () => v != null && v > 0 ? v : null,
                  )),
                ),
                FutureBuilder<List<WorkflowRow>>(
                  future: _workflowsFuture,
                  builder: (context, snap) => _select<String>('Workflow', _f.workflow, const [
                    (null, 'Any'),
                    ('in_progress', 'In a workflow now'),
                    ('approved', 'Workflow approved'),
                    ('rejected', 'Workflow rejected'),
                    ('any', 'Ever routed'),
                    ('none', 'Never routed'),
                  ], (v) => setState(() => _f = _f.copyWith(workflow: () => v))),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(Icons.event_outlined, size: 16),
                      label: Text(_f.createdFrom == null ? 'Registered from…' : 'From ${_f.createdFrom}'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(Icons.event_outlined, size: 16),
                      label: Text(_f.createdTo == null ? 'Registered to…' : 'To ${_f.createdTo}'),
                    ),
                  ),
                  if (_f.createdFrom != null || _f.createdTo != null)
                    IconButton(
                      tooltip: 'Clear dates',
                      onPressed: () => setState(() => _f = _f.copyWith(createdFrom: () => null, createdTo: () => null)),
                      icon: const Icon(Icons.close, size: 16),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                value: _f.awaitingMe,
                onChanged: (v) => setState(() => _f = _f.copyWith(awaitingMe: v ?? false)),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Only records waiting on my approval'),
              ),
              if (_f.folderId != null)
                CheckboxListTile(
                  value: _f.includeSubfolders,
                  onChanged: (v) => setState(() => _f = _f.copyWith(includeSubfolders: v ?? false)),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Include records in subfolders of the selected folder'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            ref.read(repositoryFiltersProvider.notifier).state = ref.read(repositoryFiltersProvider).withoutFilters();
            Navigator.of(context).pop();
          },
          child: const Text('Clear all'),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            ref.read(repositorySelectionProvider.notifier).state = <int>{};
            ref.read(repositoryFiltersProvider.notifier).state = _f;
            Navigator.of(context).pop();
          },
          child: const Text('Apply filters'),
        ),
      ],
    );
  }
}

/// Short labels for the active filters (the bar above the list).
List<String> activeFilterLabels(WidgetRef ref, RepositoryFilters f) {
  String? name<T>(List<T> list, bool Function(T) test, String Function(T) label) {
    for (final x in list) {
      if (test(x)) return label(x);
    }
    return null;
  }

  final types = ref.watch(documentTypesProvider).valueOrNull ?? const [];
  final departments = ref.watch(departmentsListProvider).valueOrNull ?? const [];
  final retention = ref.watch(retentionClassesProvider).valueOrNull ?? const [];
  return [
    if (f.documentTypeId != null) 'Type: ${name(types, (t) => t.id == f.documentTypeId, (t) => t.name) ?? '#${f.documentTypeId}'}',
    if (f.classification != null) 'Classification: ${f.classification}',
    if (f.fileType != null) 'File type: ${f.fileType}',
    if (f.noDepartment) 'No department',
    if (f.entityLabel == null && f.departmentId != null)
      'Department: ${name(departments, (d) => d.id == f.departmentId, (d) => d.name) ?? '#${f.departmentId}'}',
    if (f.noClient) 'No client',
    if (f.retentionClassId != null) 'Retention: ${name(retention, (c) => c.id == f.retentionClassId, (c) => c.name) ?? '#${f.retentionClassId}'}',
    if (f.workflow != null)
      switch (f.workflow) {
        'in_progress' => 'In a workflow now',
        'none' => 'Never routed',
        'any' => 'Ever routed',
        _ => 'Workflow ${f.workflow}',
      },
    if (f.awaitingMe) 'Waiting on me',
    if (f.createdFrom != null || f.createdTo != null) 'Registered ${f.createdFrom ?? '…'} – ${f.createdTo ?? '…'}',
    if (f.includeSubfolders && f.folderId != null) 'Including subfolders',
  ];
}
