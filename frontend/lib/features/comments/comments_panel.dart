import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/access/access.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/theme/ui_config.dart';
import '../../core/widgets/confirm_dialog.dart';

/// One entry in a record's discussion thread. `kind` is 'comment', or
/// 'approval' / 'rejection' for a workflow decision (added by the server
/// when someone decides a step; never editable).
class DocumentComment {
  const DocumentComment({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.kind,
    required this.createdAt,
    this.authorRole,
    this.body,
    this.parentId,
    this.stepName,
    this.editedAt,
    this.deleted = false,
    this.mine = false,
  });

  factory DocumentComment.fromJson(Map<String, dynamic> j) {
    int? i(String k) => j[k] == null ? null : (j[k] as num).toInt();
    return DocumentComment(
      id: i('id')!,
      userId: i('user_id')!,
      authorName: '${j['author_name'] ?? 'Someone'}',
      authorRole: j['author_role'] as String?,
      kind: '${j['kind'] ?? 'comment'}',
      body: j['body'] as String?,
      parentId: i('parent_id'),
      stepName: j['step_name'] as String?,
      createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
      editedAt: j['edited_at'] == null ? null : DateTime.tryParse('${j['edited_at']}')?.toLocal(),
      deleted: j['deleted_at'] != null,
      mine: j['mine'] == true,
    );
  }

  final int id;
  final int userId;
  final String authorName;
  final String? authorRole;
  final String kind;
  final String? body;
  final int? parentId;
  final String? stepName;
  final DateTime createdAt;
  final DateTime? editedAt;
  final bool deleted;
  final bool mine;

  bool get isDecision => kind == 'approval' || kind == 'rejection';
}

class CommentThread {
  const CommentThread({required this.comments, required this.canComment, this.pendingStepName});

  final List<DocumentComment> comments;
  final bool canComment;

  /// Set when the caller has a pending approval step on this record — their
  /// comments are tagged with it.
  final String? pendingStepName;
}

class CommentsApi {
  CommentsApi(this._client);

  final ApiClient _client;

  Future<CommentThread> thread(int documentId) async {
    final r = await _client.get('/api/documents/$documentId/comments', silent403: true);
    return _client.unwrap(r, (d) {
      final m = d as Map<String, dynamic>;
      return CommentThread(
        comments: [for (final c in (m['comments'] as List? ?? const [])) DocumentComment.fromJson(c as Map<String, dynamic>)],
        canComment: m['canComment'] == true,
        pendingStepName: (m['pendingStep'] as Map?)?['stepName'] as String?,
      );
    });
  }

  Future<void> add(int documentId, String body, {int? parentId}) async {
    final r = await _client.post('/api/documents/$documentId/comments', data: {'body': body, 'parentId': ?parentId});
    _client.unwrap(r, (_) => null);
  }

  Future<void> edit(int documentId, int commentId, String body) async {
    final r = await _client.put('/api/documents/$documentId/comments/$commentId', data: {'body': body});
    _client.unwrap(r, (_) => null);
  }

  Future<void> remove(int documentId, int commentId) async {
    final r = await _client.delete('/api/documents/$documentId/comments/$commentId');
    _client.unwrap(r, (_) => null);
  }
}

final commentsApiProvider = Provider<CommentsApi>((ref) => CommentsApi(ref.watch(apiClientProvider)));

final commentThreadProvider = FutureProvider.autoDispose.family<CommentThread, int>((ref, documentId) => ref.watch(commentsApiProvider).thread(documentId));

/// The discussion under a record: comments from people allowed to comment,
/// plus everyone with a pending approval step on it (their comments carry
/// the step name), plus approve/reject decisions with their reasons.
class CommentsPanel extends ConsumerStatefulWidget {
  const CommentsPanel({super.key, required this.documentId, this.maxHeight = 520, this.framed = true});

  final int documentId;
  final double maxHeight;
  final bool framed;

  @override
  ConsumerState<CommentsPanel> createState() => _CommentsPanelState();
}

class _CommentsPanelState extends ConsumerState<CommentsPanel> {
  final _input = TextEditingController();
  DocumentComment? _replyTo;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(commentsApiProvider).add(widget.documentId, text, parentId: _replyTo?.id);
      _input.clear();
      _replyTo = null;
      ref.invalidate(commentThreadProvider(widget.documentId));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(DocumentComment c) async {
    final text = await ConfirmDialog.show(context, title: 'Edit comment', fieldLabel: 'Comment', initialFieldValue: c.body ?? '', okLabel: 'Save');
    if (text == null || text.trim().isEmpty) return;
    try {
      await ref.read(commentsApiProvider).edit(widget.documentId, c.id, text.trim());
      ref.invalidate(commentThreadProvider(widget.documentId));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _remove(DocumentComment c) async {
    final ok = await ConfirmDialog.show(context, title: 'Remove this comment?', body: 'It stays in the thread as "removed".', okLabel: 'Remove', danger: true);
    if (ok == null) return;
    try {
      await ref.read(commentsApiProvider).remove(widget.documentId, c.id);
      ref.invalidate(commentThreadProvider(widget.documentId));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!ref.watch(accessProvider).isEnabled('comments')) return const SizedBox.shrink();
    final threadAsync = ref.watch(commentThreadProvider(widget.documentId));
    final isAdmin = ref.watch(accessProvider).role == 'System Administrator';

    final body = threadAsync.when(
      loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(12),
        child: Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.ink2, fontSize: 12)),
      ),
      data: (thread) {
        final byId = {for (final c in thread.comments) c.id: c};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Icon(Icons.forum_outlined, size: 15, color: tokens.accD),
                  const SizedBox(width: 6),
                  Text('DISCUSSION', style: TextStyle(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: tokens.ink3)),
                  const SizedBox(width: 6),
                  Text('${thread.comments.where((c) => !c.deleted).length}', style: TextStyle(fontSize: 11, color: tokens.ink2)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Refresh',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.refresh, size: 16),
                    onPressed: () => ref.invalidate(commentThreadProvider(widget.documentId)),
                  ),
                ],
              ),
            ),
            if (thread.pendingStepName != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(8),
                color: tokens.warn.withValues(alpha: 0.1),
                child: Text(
                  'You have the "${thread.pendingStepName}" approval step — your comments are tagged with it.',
                  style: TextStyle(fontSize: 11.5, color: tokens.ink),
                ),
              ),
            Flexible(
              child: thread.comments.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('No comments yet.', style: TextStyle(color: tokens.ink3, fontSize: 12), textAlign: TextAlign.center),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      itemCount: thread.comments.length,
                      itemBuilder: (context, i) {
                        final c = thread.comments[i];
                        return _CommentTile(
                          comment: c,
                          parent: c.parentId == null ? null : byId[c.parentId],
                          canReply: thread.canComment && !c.deleted,
                          onReply: () => setState(() => _replyTo = c),
                          onEdit: c.mine && !c.isDecision && !c.deleted ? () => _edit(c) : null,
                          onRemove: (c.mine || isAdmin) && !c.isDecision && !c.deleted ? () => _remove(c) : null,
                        );
                      },
                    ),
            ),
            Divider(height: 1, color: tokens.line),
            if (thread.canComment)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_replyTo != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text('Replying to ${_replyTo!.authorName}', style: TextStyle(fontSize: 11, color: tokens.accD)),
                          ),
                          InkWell(onTap: () => setState(() => _replyTo = null), child: Icon(Icons.close, size: 14, color: tokens.ink3)),
                        ],
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: 5000,
                            buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                            decoration: const InputDecoration(isDense: true, hintText: 'Add a comment…'),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          tooltip: 'Post',
                          onPressed: _sending ? null : _send,
                          icon: _sending
                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send, size: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text('You can read this discussion but not comment.', style: TextStyle(fontSize: 11, color: tokens.ink3)),
              ),
          ],
        );
      },
    );

    final content = ConstrainedBox(constraints: BoxConstraints(maxHeight: widget.maxHeight), child: body);
    if (!widget.framed) return content;
    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      child: content,
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, required this.parent, required this.canReply, required this.onReply, this.onEdit, this.onRemove});

  final DocumentComment comment;
  final DocumentComment? parent;
  final bool canReply;
  final VoidCallback onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  static String _when(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    if (d.inDays < 7) return '${d.inDays} d ago';
    return '${t.day}/${t.month}/${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c = comment;
    final decisionColor = c.kind == 'approval' ? tokens.ok : tokens.bad;
    final initials = c.authorName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

    return Padding(
      padding: EdgeInsets.only(bottom: 10, left: c.parentId == null ? 0 : 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: (c.isDecision ? decisionColor : tokens.acc).withValues(alpha: 0.15),
            child: c.isDecision
                ? Icon(c.kind == 'approval' ? Icons.check : Icons.close, size: 14, color: decisionColor)
                : Text(initials, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: tokens.accD)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.isDecision ? decisionColor.withValues(alpha: 0.07) : tokens.surf2.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(6),
                border: c.isDecision ? Border(left: BorderSide(color: decisionColor, width: 3)) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(c.authorName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      if (c.authorRole != null) Text(c.authorRole!, style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                      if (c.isDecision)
                        Text(c.kind == 'approval' ? 'APPROVED' : 'REJECTED', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: decisionColor)),
                      if (c.stepName != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          color: tokens.warn.withValues(alpha: 0.15),
                          child: Text('Step: ${c.stepName}', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: tokens.ink)),
                        ),
                    ],
                  ),
                  if (parent != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '↳ ${parent!.authorName}: ${parent!.body ?? 'removed'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: tokens.ink3, fontStyle: FontStyle.italic),
                      ),
                    ),
                  const SizedBox(height: 3),
                  c.deleted
                      ? Text('Comment removed', style: TextStyle(fontSize: 12, color: tokens.ink3, fontStyle: FontStyle.italic))
                      : SelectableText(c.body ?? '', style: const TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('${_when(c.createdAt)}${c.editedAt != null ? ' · edited' : ''}', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                      const Spacer(),
                      if (canReply) _link(context, 'Reply', onReply),
                      if (onEdit != null) _link(context, 'Edit', onEdit!),
                      if (onRemove != null) _link(context, 'Remove', onRemove!, danger: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _link(BuildContext context, String label, VoidCallback onTap, {bool danger = false}) => Padding(
    padding: const EdgeInsets.only(left: 10),
    child: InkWell(
      onTap: onTap,
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: danger ? context.tokens.bad : context.tokens.accD)),
    ),
  );
}

/// Opens a record's discussion in a dialog (used from Approvals).
Future<void> showCommentsDialog(BuildContext context, {required int documentId, required String title}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      content: SizedBox(width: 560, child: CommentsPanel(documentId: documentId, maxHeight: 560, framed: false)),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
    ),
  );
}
