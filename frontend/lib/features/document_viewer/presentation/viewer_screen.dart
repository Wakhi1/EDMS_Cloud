import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/progress_view.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/access/access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/models/document_record.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/utils/file_saver/file_saver.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/document_preview/csv_preview.dart';
import '../../../core/widgets/document_preview/docx_preview.dart';
import '../../../core/widgets/document_preview/pdf_preview.dart';
import '../../../core/widgets/document_preview/text_preview.dart';
import '../../../core/widgets/document_preview/unsupported_file_card.dart';
import '../../../core/widgets/document_preview/xlsx_preview.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/result_dialog.dart';
import '../../../core/widgets/status_chip.dart';
import '../../clients/checklists/checklist_link_dialog.dart' show fileRecordUnderChecklist;
import '../../comments/comments_panel.dart';
import '../../repository/presentation/repository_extras.dart' show WorkflowStageBadge, workflowDetails;
import '../../sharing/presentation/sharing_screen.dart' show shareDocument;
import '../providers/viewer_providers.dart';
import 'extracted_text_panel.dart';
import 'route_for_approval_dialog.dart';

class ViewerScreen extends ConsumerWidget {
  const ViewerScreen({super.key, required this.documentId});

  final String documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(documentId);
    if (id == null) {
      return const EmptyState(message: 'Invalid record reference.');
    }
    final detailAsync = ref.watch(documentDetailProvider(id));

    return detailAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorState(message: error is ApiException ? error.message : '$error', onRetry: () => ref.invalidate(documentDetailProvider(id))),
      data: (doc) => _ViewerBody(doc: doc),
    );
  }
}

class _ViewerBody extends ConsumerStatefulWidget {
  const _ViewerBody({required this.doc});

  final DocumentRecord doc;

  @override
  ConsumerState<_ViewerBody> createState() => _ViewerBodyState();
}

class _ViewerBodyState extends ConsumerState<_ViewerBody> {
  bool _downloading = false;
  bool _routing = false;
  bool _declaring = false;

  /// 0 = preview, 1 = extracted text.
  int _tab = 0;

  bool _previewLoading = false;
  Uint8List? _previewBytes;
  String? _previewContentType;
  String? _previewFileName;
  String? _previewError;
  int _previewReceived = 0;
  int _previewTotal = -1;
  final _previewWatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    if (widget.doc.classification != 'confidential') {
      _loadPreview();
    }
  }

  Future<void> _loadPreview({String? reason}) async {
    setState(() {
      _previewLoading = true;
      _previewError = null;
      _previewReceived = 0;
      _previewTotal = -1;
    });
    _previewWatch
      ..reset()
      ..start();
    var lastPaint = 0;
    try {
      final doc = widget.doc;
      final content = await ref
          .read(documentsApiProvider)
          .content(
            doc.id,
            reason: reason,
            cacheKey: '${doc.id}:${doc.currentVersionNo ?? 0}:${doc.updatedAt ?? ''}',
            onProgress: (received, total) {
              // Repaint at most ~10 times a second on a fast connection.
              final now = _previewWatch.elapsedMilliseconds;
              if (!mounted || (now - lastPaint < 100 && received < total)) return;
              lastPaint = now;
              setState(() {
                _previewReceived = received;
                _previewTotal = total;
              });
            },
          );
      if (!mounted) return;
      setState(() {
        _previewBytes = Uint8List.fromList(content.bytes);
        _previewContentType = content.contentType;
        _previewFileName = content.fileName;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _previewError = e.message);
    } finally {
      if (mounted) setState(() => _previewLoading = false);
    }
  }

  Future<void> _revealConfidentialPreview() async {
    final doc = widget.doc;
    final reason = await ConfirmDialog.show(
      context,
      title: 'View ${doc.recordNo}',
      body: 'Confidential records require a stated reason to open, written to the audit trail.',
      fieldLabel: 'Reason for access',
      okLabel: 'View record',
    );
    if (reason == null) return;
    await _loadPreview(reason: reason);
  }

  Future<void> _declareFinal() async {
    final doc = widget.doc;
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Declare ${doc.recordNo} final?',
      body:
          'This starts the retention clock — the record moves to "declared final" and its retention due date '
          'is computed from its retention class. This cannot be undone from the Viewer.',
      rows: [('Record', doc.title), ('Classification', doc.classification)],
      okLabel: 'Declare final',
      danger: true,
    );
    if (confirmed == null) return;

    setState(() => _declaring = true);
    try {
      await ref.read(documentsApiProvider).declareFinal(doc.id);
      ref.invalidate(documentDetailProvider(doc.id));
      if (mounted) {
        await ResultDialog.showSuccess(context, 'Record declared final — retention clock started.');
      }
    } on ApiException catch (e) {
      if (mounted) await ResultDialog.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _declaring = false);
    }
  }

  Future<void> _routeForApproval() async {
    final workflowId = await showDialog<int>(context: context, builder: (_) => const RouteForApprovalDialog());
    if (workflowId == null) return;

    setState(() => _routing = true);
    try {
      await ref.read(workflowApiProvider).startInstance(workflowId: workflowId, documentId: widget.doc.id);
      ref.invalidate(documentDetailProvider(widget.doc.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Routed for approval.')));
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  Future<void> _download() async {
    final doc = widget.doc;
    String? reason;
    if (doc.classification == 'confidential') {
      reason = await ConfirmDialog.show(
        context,
        title: 'Download a copy of ${doc.recordNo}',
        body: 'Confidential records require a stated reason to open, written to the audit trail.',
        fieldLabel: 'Reason for access',
        okLabel: 'Download',
      );
      if (reason == null) return; // cancelled
    }

    setState(() => _downloading = true);
    try {
      final content = await ref.read(documentsApiProvider).content(doc.id, reason: reason, download: true);
      final fileName = content.fileName ?? '${doc.recordNo}.pdf';
      final saved = await saveBytes(bytes: content.bytes, fileName: fileName, mimeType: content.contentType);
      if (mounted && saved) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved $fileName')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final tokens = context.tokens;
    final width = MediaQuery.sizeOf(context).width;
    final showPanelBeside = width >= 1000;
    final narrow = width < 640;

    // --- Header: breadcrumb, title, status line, actions ---------------------
    Widget crumb(String label, {VoidCallback? onTap}) => InkWell(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, color: onTap != null ? tokens.accD : tokens.ink3, fontWeight: onTap != null ? FontWeight.w600 : FontWeight.w400),
      ),
    );
    final folderParts = (doc.folderPath ?? '').split(' / ').where((p) => p.isNotEmpty).toList();
    final breadcrumb = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        InkWell(
          onTap: () => context.go(RoutePaths.repository),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.caretLeft, size: 12, color: tokens.accD),
              const SizedBox(width: 2),
              Text(
                'Repository',
                style: TextStyle(fontSize: 11.5, color: tokens.accD, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        for (final part in folderParts) ...[Icon(PhosphorIconsRegular.caretRight, size: 10, color: tokens.ink3), crumb(part)],
        Icon(PhosphorIconsRegular.caretRight, size: 10, color: tokens.ink3),
        crumb(doc.recordNo),
      ],
    );

    Widget chip(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      color: color.withValues(alpha: 0.12),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 9.5, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: color),
      ),
    );
    final classificationColor = switch (doc.classification) {
      'confidential' => tokens.bad,
      'restricted' => tokens.warn,
      'public' => tokens.ok,
      _ => tokens.info,
    };

    final busy = const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2));
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Hidden when the record (or the role) doesn't allow downloading —
        // the server refuses it too.
        if (doc.may('download'))
          ElevatedButton.icon(
            onPressed: _downloading ? null : _download,
            icon: _downloading ? busy : const Icon(PhosphorIconsRegular.downloadSimple, size: 15),
            label: const Text('Download'),
          )
        else
          Tooltip(
            message: 'Your access to this record does not include downloading',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.file_download_off_outlined, size: 15, color: tokens.ink3),
                const SizedBox(width: 4),
                Text('View only', style: TextStyle(fontSize: 12, color: tokens.ink3)),
              ],
            ),
          ),
        if (doc.status == 'approved' && doc.may('edit'))
          OutlinedButton.icon(
            onPressed: _declaring ? null : _declareFinal,
            icon: _declaring ? busy : const Icon(PhosphorIconsRegular.sealCheck, size: 15),
            label: const Text('Declare final'),
          )
        else if ((doc.status == 'draft' || doc.status == 'rejected') && doc.may('edit') && ref.watch(accessProvider).isEnabled('workflow'))
          OutlinedButton.icon(
            onPressed: _routing ? null : _routeForApproval,
            icon: _routing ? busy : const Icon(PhosphorIconsRegular.flowArrow, size: 15),
            label: const Text('Route for approval'),
          ),
        PopupMenuButton<String>(
          tooltip: 'More actions',
          icon: Icon(PhosphorIconsBold.dotsThreeVertical, size: 18, color: tokens.ink2),
          onSelected: (v) {
            switch (v) {
              case 'versions':
                context.go(RoutePaths.versionsFor('${doc.id}'));
              case 'access':
                context.go('/permissions/document/${doc.id}');
              case 'route':
                _routeForApproval();
              case 'share':
                shareDocument(context, ref, doc);
              case 'checklist':
                fileRecordUnderChecklist(context, ref, doc, onDone: () => ref.invalidate(documentDetailProvider(doc.id)));
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'versions', child: Text('Version history')),
            if (doc.may('edit') && ref.watch(accessProvider).can('clients', 'edit'))
              const PopupMenuItem(value: 'checklist', child: Text('File under client checklist…')),
            if (doc.may('manage_access')) const PopupMenuItem(value: 'access', child: Text('Manage access')),
            if (doc.may('share') && doc.status != 'archived' && doc.status != 'disposed') const PopupMenuItem(value: 'share', child: Text('Share link…')),
            if (doc.status != 'draft' && doc.status != 'rejected' && doc.may('edit') && ref.watch(accessProvider).isEnabled('workflow'))
              const PopupMenuItem(value: 'route', child: Text('Route for approval')),
          ],
        ),
      ],
    );

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        breadcrumb,
        const SizedBox(height: 8),
        Flex(
          direction: narrow ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            Flexible(
              fit: narrow ? FlexFit.loose : FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.title, style: Theme.of(context).textTheme.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        doc.recordNo,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tokens.accD),
                      ),
                      StatusChip.forDocumentStatus(doc.status),
                      chip(doc.classification, classificationColor),
                      WorkflowStageBadge(doc: doc, showDone: true),
                      if (doc.inWorkflow && doc.workflowWaitingOn != null)
                        Text('Waiting on ${doc.workflowWaitingOn}', style: TextStyle(fontSize: 12, color: tokens.ink2)),
                      if (doc.documentType != null) Text(doc.documentType!, style: TextStyle(fontSize: 12, color: tokens.ink2)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: narrow ? 0 : 16, height: narrow ? 12 : 0),
            actions,
          ],
        ),
      ],
    );

    // --- Details panel -------------------------------------------------------
    Widget section(String title, List<(String, String?)> rows) {
      final present = rows.where((r) => r.$2 != null && r.$2!.isNotEmpty).toList();
      if (present.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: TextStyle(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: tokens.ink3),
            ),
            const SizedBox(height: 6),
            for (final (k, v) in present)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 104,
                      child: Text(k, style: TextStyle(fontSize: 12, color: tokens.ink2)),
                    ),
                    Expanded(
                      child: SelectableText(v!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    String? sizeLabel() {
      final bytes = doc.sizeBytes;
      if (bytes == null) return null;
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    String? day(String? iso) {
      final t = DateTime.tryParse(iso ?? '')?.toLocal();
      if (t == null) return null;
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${t.day} ${months[t.month - 1]} ${t.year}';
    }

    final panel = Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          section('Record', [
            ('Record no.', doc.recordNo),
            ('Type', doc.documentType),
            ('File plan', doc.folderPath),
            ('Department', doc.department),
            ('Client', doc.clientName),
            ('Custodian', doc.ownerName),
            ('Retention', doc.retentionClassName),
          ]),
          if (doc.capabilities != null) section('Your access', [('Allowed', doc.capabilities!.map((c) => kCapabilityLabels[c]?.$1 ?? c).join(', '))]),
          if (doc.workflowStatus != null) section('Workflow', [for (final (k, v) in workflowDetails(doc)) (k, v)]),
          section('Member', [('Name', doc.memberName), ('Number', doc.memberNumber)]),
          section('File', [
            ('File name', doc.fileName),
            ('Version', doc.currentVersionNo != null ? 'v${doc.currentVersionNo}' : null),
            ('Pages', doc.pageCount != null ? doc.pagesLabel : null),
            ('Size', sizeLabel()),
            ('Stored in', doc.storageProvider),
          ]),
          section('History', [('Registered', day(doc.createdAt)), ('Last updated', day(doc.updatedAt))]),
        ],
      ),
    );

    Widget messageBox({required IconData icon, required String message, Widget? action}) {
      return Container(
        clipBehavior: context.ui.cardClip,
        decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: tokens.ink3),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(color: tokens.ink2),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      );
    }

    final Widget renderedPreview;
    if (doc.classification == 'confidential' && _previewBytes == null && !_previewLoading) {
      renderedPreview = SizedBox(
        height: 260,
        child: messageBox(
          icon: Icons.lock_outline,
          message: 'This is a confidential record. Viewing it requires a stated reason, written to the audit trail.',
          action: ElevatedButton(onPressed: _revealConfidentialPreview, child: const Text('View record')),
        ),
      );
    } else if (_previewLoading) {
      final seconds = _previewWatch.elapsedMilliseconds / 1000;
      renderedPreview = SizedBox(
        height: 260,
        child: Center(
          child: ProgressView(
            value: _previewTotal > 0 ? _previewReceived / _previewTotal : null,
            label: _previewReceived == 0 ? 'Preparing the document…' : 'Loading document',
            detail: _previewReceived == 0
                ? (seconds > 3 ? 'Large files are decrypted and checked on the server first' : null)
                : ProgressView.bytesDetail(
                    context,
                    _previewReceived,
                    _previewTotal > 0 ? _previewTotal : null,
                    bytesPerSecond: seconds > 0 ? _previewReceived / seconds : null,
                  ),
          ),
        ),
      );
    } else if (_previewError != null) {
      renderedPreview = SizedBox(
        height: 260,
        child: messageBox(
          icon: Icons.error_outline,
          message: _previewError!,
          action: OutlinedButton(onPressed: () => _loadPreview(), child: const Text('Retry')),
        ),
      );
    } else if (_previewBytes case final bytes?) {
      final contentType = _previewContentType ?? '';

      // The viewer panel around it draws the border; size to the window so
      // the document gets the room (between 480 and 1000 px tall).
      final fill = (MediaQuery.sizeOf(context).height - 240).clamp(480.0, 1000.0);
      Widget framed(Widget child, {double? height}) => Container(height: height ?? fill, color: tokens.surf2.withValues(alpha: 0.4), child: child);

      const docxType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      const xlsxType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

      if (contentType.startsWith('image/')) {
        renderedPreview = framed(
          InteractiveViewer(
            child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
          ),
        );
      } else if (contentType == 'application/pdf') {
        renderedPreview = framed(PdfPreview(bytes: bytes));
      } else if (contentType == docxType) {
        renderedPreview = framed(DocxPreview(bytes: bytes));
      } else if (contentType == xlsxType) {
        renderedPreview = framed(XlsxPreview(bytes: bytes));
      } else if (contentType == 'text/csv') {
        renderedPreview = framed(CsvPreview(bytes: bytes));
      } else if (contentType == 'text/plain') {
        renderedPreview = framed(TextPreview(bytes: bytes));
      } else {
        // Legacy binary .doc/.xls (distinct formats from the OOXML docx/
        // xlsx above — neither viewer package parses them) and anything
        // else fall back to a professional file-type card rather than
        // attempting a render likely to fail.
        renderedPreview = SizedBox(
          height: 260,
          child: UnsupportedFileCard(
            fileName: _previewFileName ?? doc.title,
            contentType: contentType,
            sizeBytes: bytes.length,
            onDownload: _downloading || !doc.may('download') ? null : _download,
          ),
        );
      }
    } else {
      renderedPreview = SizedBox(
        height: 260,
        child: messageBox(icon: Icons.description_outlined, message: 'Preview not available.'),
      );
    }

    Widget tab(int index, String label, IconData icon) => InkWell(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: _tab == index ? tokens.acc : Colors.transparent, width: 2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: _tab == index ? tokens.accD : tokens.ink2),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: _tab == index ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );

    final preview = Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line), color: tokens.surf),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.line)),
            ),
            child: Row(children: [tab(0, 'Preview', PhosphorIconsRegular.eye), tab(1, 'Extracted text', PhosphorIconsRegular.textAa)]),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: _tab == 0 ? renderedPreview : SizedBox(height: 600, child: ExtractedTextPanel(documentId: doc.id)),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(narrow ? 12 : 20, 14, narrow ? 12 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 16),
          if (showPanelBeside)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: preview),
                const SizedBox(width: 16),
                SizedBox(
                  width: 340,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      panel,
                      const SizedBox(height: 16),
                      CommentsPanel(documentId: doc.id),
                    ],
                  ),
                ),
              ],
            )
          else ...[
            preview,
            const SizedBox(height: 16),
            panel,
            const SizedBox(height: 16),
            CommentsPanel(documentId: doc.id),
          ],
        ],
      ),
    );
  }
}
