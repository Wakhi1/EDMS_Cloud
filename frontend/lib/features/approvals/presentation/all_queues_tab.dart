import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/stat_grid.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../../core/models/user_row.dart';
import '../../users/providers/users_providers.dart';
import '../providers/approvals_providers.dart';

/// One pending workflow step anywhere in the organisation.
class QueueItem {
  QueueItem(Map<String, dynamic> j)
    : approvalId = (j['approval_id'] as num).toInt(),
      documentId = (j['document_id'] as num).toInt(),
      recordNo = '${j['record_no'] ?? ''}',
      title = '${j['title'] ?? ''}',
      documentType = j['document_type'] as String?,
      workflowName = j['workflow_name'] as String?,
      stepName = '${j['step_name'] ?? ''}',
      stepOrder = (j['step_order'] as num?)?.toInt(),
      stepCount = (j['step_count'] as num?)?.toInt(),
      approverId = (j['approver_id'] as num?)?.toInt(),
      approverName = j['approver_name'] as String?,
      isMine = j['is_mine'] == true,
      slaDays = (j['sla_days'] as num?)?.toInt(),
      requiresSignature = j['requires_signature'] == true || j['requires_signature'] == 1,
      escalated = j['escalated_at'] != null,
      waitingSince = DateTime.tryParse('${j['assigned_at'] ?? j['started_at'] ?? ''}')?.toLocal();

  final int approvalId;
  final int documentId;
  final String recordNo;
  final String title;
  final String? documentType;
  final String? workflowName;
  final String stepName;
  final int? stepOrder;
  final int? stepCount;
  final int? approverId;
  final String? approverName;
  final bool isMine;
  final int? slaDays;
  final bool requiresSignature;
  final bool escalated;
  final DateTime? waitingSince;

  int get daysWaiting => waitingSince == null ? 0 : DateTime.now().difference(waitingSince!).inDays;
  bool get overdue => escalated || (slaDays != null && slaDays! > 0 && daysWaiting > slaDays!);
}

final allQueuesProvider = FutureProvider.autoDispose<List<QueueItem>>((ref) async {
  final rows = await ref.watch(approvalsApiProvider).allQueues();
  return rows.map(QueueItem.new).toList();
});

final _queueSearchProvider = StateProvider.autoDispose<String>((ref) => '');
final _queueApproverProvider = StateProvider.autoDispose<int?>((ref) => null);
final _queueOverdueProvider = StateProvider.autoDispose<bool>((ref) => false);

/// Approvals → All queues (System Administrators): every pending step, who
/// it waits on, and the power to decide it on their behalf or reassign it.
class AllQueuesTab extends ConsumerWidget {
  const AllQueuesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(allQueuesProvider);
    final search = ref.watch(_queueSearchProvider).toLowerCase();
    final approver = ref.watch(_queueApproverProvider);
    final overdueOnly = ref.watch(_queueOverdueProvider);
    final all = async.valueOrNull ?? const <QueueItem>[];
    final approvers = <int, String>{
      for (final i in all)
        if (i.approverId != null) i.approverId!: i.approverName ?? 'User #${i.approverId}',
    };
    final items = all
        .where(
          (i) =>
              (approver == null || i.approverId == approver) &&
              (!overdueOnly || i.overdue) &&
              (search.isEmpty ||
                  i.recordNo.toLowerCase().contains(search) ||
                  i.title.toLowerCase().contains(search) ||
                  (i.workflowName ?? '').toLowerCase().contains(search) ||
                  i.stepName.toLowerCase().contains(search)),
        )
        .toList();
    final width = MediaQuery.sizeOf(context).width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatGrid(
          items: [
            StatItem(
              Icons.pending_actions,
              'Pending steps',
              async.hasValue ? '${all.length}' : '…',
              color: tokens.warn,
              onTap: () => ref.read(_queueOverdueProvider.notifier).state = false,
            ),
            StatItem(
              Icons.alarm,
              'Overdue',
              '${all.where((i) => i.overdue).length}',
              color: all.any((i) => i.overdue) ? tokens.bad : tokens.ok,
              onTap: () => ref.read(_queueOverdueProvider.notifier).state = true,
            ),
            StatItem(Icons.people_outline, 'Approvers waited on', '${approvers.length}'),
            StatItem(Icons.description_outlined, 'Records', '${all.map((i) => i.documentId).toSet().length}'),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: width < 700 ? width - 40 : 300,
              child: TextField(
                decoration: const InputDecoration(isDense: true, prefixIcon: Icon(Icons.search, size: 18), hintText: 'Search record, title, workflow, step'),
                onChanged: (v) => ref.read(_queueSearchProvider.notifier).state = v,
              ),
            ),
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<int?>(
                initialValue: approver,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true, labelText: 'Waiting on'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Anyone')),
                  for (final e in approvers.entries)
                    DropdownMenuItem<int?>(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => ref.read(_queueApproverProvider.notifier).state = v,
              ),
            ),
            FilterChip(label: const Text('Overdue only'), selected: overdueOnly, onSelected: (v) => ref.read(_queueOverdueProvider.notifier).state = v),
            IconButton(tooltip: 'Refresh', icon: const Icon(Icons.refresh), onPressed: () => ref.invalidate(allQueuesProvider)),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorState(message: e is ApiException ? e.message : '$e', onRetry: () => ref.invalidate(allQueuesProvider)),
            data: (_) => items.isEmpty ? const EmptyState(message: 'No pending workflow steps match.') : _QueueTable(items: items),
          ),
        ),
      ],
    );
  }
}

class _QueueTable extends ConsumerWidget {
  const _QueueTable({required this.items});

  final List<QueueItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final showWorkflow = w >= 900;
        final showWaiting = w >= 640;
        Widget head(String t, {int flex = 1}) => Expanded(
          flex: flex,
          child: Text(
            t.toUpperCase(),
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 10.5, letterSpacing: 0.4, color: tokens.ink2),
          ),
        );
        return Container(
          clipBehavior: context.ui.cardClip,
          decoration: BoxDecoration(borderRadius: context.ui.cardRadius, color: tokens.surf, border: context.ui.cardBorder(tokens.line)),
          child: Column(
            children: [
              Container(
                color: tokens.surf2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    head('Record', flex: 4),
                    if (showWorkflow) head('Workflow / step', flex: 3),
                    head('Waiting on', flex: 2),
                    if (showWaiting) head('Waiting', flex: 1),
                    const SizedBox(width: 150),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final it = items[i];
                    final stepLabel = '${it.stepName}${it.stepOrder != null && it.stepCount != null ? ' (${it.stepOrder}/${it.stepCount})' : ''}';
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: i.isOdd ? tokens.surf2.withValues(alpha: 0.35) : null,
                        border: Border(
                          top: BorderSide(color: tokens.line),
                          left: BorderSide(color: it.overdue ? tokens.bad : Colors.transparent, width: 3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: InkWell(
                              onTap: () => context.go(RoutePaths.viewerFor('${it.documentId}')),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    it.recordNo,
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: tokens.accD),
                                  ),
                                  Text(it.title, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                  if (!showWorkflow)
                                    Text(
                                      '${it.workflowName ?? ''} · $stepLabel',
                                      style: TextStyle(fontSize: 11, color: tokens.ink3),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (showWorkflow)
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(it.workflowName ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          stepLabel,
                                          style: TextStyle(fontSize: 11, color: tokens.ink3),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (it.requiresSignature) ...[const SizedBox(width: 4), Icon(Icons.draw_outlined, size: 13, color: tokens.ink3)],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          Expanded(
                            flex: 2,
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(it.approverName ?? '—', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                ),
                                if (it.isMine) ...[const SizedBox(width: 4), TagChip('you', color: tokens.info)],
                              ],
                            ),
                          ),
                          if (showWaiting)
                            Expanded(
                              child: Text(
                                '${it.daysWaiting}d${it.slaDays != null ? ' / ${it.slaDays}' : ''}',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: it.overdue ? tokens.bad : tokens.ink2),
                              ),
                            ),
                          SizedBox(
                            width: 150,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  tooltip: it.isMine ? 'Approve' : 'Approve on their behalf',
                                  icon: Icon(Icons.check_circle_outline, color: tokens.ok),
                                  onPressed: () => _decide(context, ref, it, approve: true),
                                ),
                                IconButton(
                                  tooltip: it.isMine ? 'Reject' : 'Reject on their behalf',
                                  icon: Icon(Icons.cancel_outlined, color: tokens.bad),
                                  onPressed: () => _decide(context, ref, it, approve: false),
                                ),
                                IconButton(tooltip: 'Reassign', icon: const Icon(Icons.swap_horiz), onPressed: () => _reassign(context, ref, it)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(allQueuesProvider);
    ref.invalidate(approvalsInboxProvider);
    ref.invalidate(dashboardApprovalsProvider);
  }

  Future<void> _decide(BuildContext context, WidgetRef ref, QueueItem it, {required bool approve}) async {
    final reason = TextEditingController();
    final verb = approve ? 'Approve' : 'Reject';
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$verb ${it.recordNo}${it.isMine ? '' : ' as administrator'}'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(it.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('${it.workflowName ?? 'Workflow'} · ${it.stepName} · waiting on ${it.approverName ?? 'unknown'}'),
              if (!it.isMine) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: context.tokens.warn.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    'This decides the step on ${it.approverName ?? 'the approver'}\'s behalf. It is recorded as an administrator override, '
                    'with your name and reason, in the record\'s comments and the audit trail.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: reason,
                autofocus: true,
                maxLines: 3,
                decoration: InputDecoration(labelText: it.isMine ? 'Comment (optional)' : 'Reason *', border: const OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: approve ? null : FilledButton.styleFrom(backgroundColor: context.tokens.bad),
            onPressed: () {
              if (!it.isMine && reason.text.trim().isEmpty) return;
              Navigator.of(c).pop(true);
            },
            child: Text(verb),
          ),
        ],
      ),
    );
    if (go != true) return;
    try {
      final api = ref.read(approvalsApiProvider);
      final comment = reason.text.trim();
      if (approve) {
        await api.approve(it.approvalId, comment: comment.isEmpty ? null : comment);
      } else {
        await api.reject(it.approvalId, comment: comment.isEmpty ? null : comment);
      }
      _refresh(ref);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${it.recordNo}: step ${approve ? 'approved' : 'rejected'}.')));
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _reassign(BuildContext context, WidgetRef ref, QueueItem it) async {
    final List<UserRow> loaded = await ref.read(usersListProvider.future);
    final users = loaded
        .where((u) => u.isActive && u.id != it.approverId)
        .toList();
    if (!context.mounted) return;
    int? to;
    final reason = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text('Reassign ${it.stepName}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${it.recordNo} is waiting on ${it.approverName ?? 'unknown'}.'),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: to,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Give the step to *'),
                  items: [
                    for (final u in users)
                      DropdownMenuItem(
                        value: u.id,
                        child: Text('${u.fullName} — ${u.roleName}', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => set(() => to = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reason,
                  decoration: const InputDecoration(labelText: 'Reason *'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (to == null || reason.text.trim().isEmpty) return;
                Navigator.of(c).pop(true);
              },
              child: const Text('Reassign'),
            ),
          ],
        ),
      ),
    );
    if (go != true || to == null) return;
    try {
      await ref.read(approvalsApiProvider).reassign(it.approvalId, userId: to!, reason: reason.text.trim());
      _refresh(ref);
    } on ApiException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
