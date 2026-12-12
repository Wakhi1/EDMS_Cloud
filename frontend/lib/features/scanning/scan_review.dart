import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/theme/pspf_tokens.dart';
import 'scan_page_tools.dart';

/// One page in the review: its current (corrected) image and the image as
/// scanned, for "Reset page".
class ReviewPage {
  ReviewPage({required this.id, required this.image, required this.original});

  final int id;
  final PageImage image;
  final PageImage original;

  ReviewPage withImage(PageImage next) => ReviewPage(id: id, image: next, original: original);
}

/// Builds a PDF from the reviewed pages in the app itself — used when the
/// scan bridge can't (older bridge, or its PDF step failed). No text layer:
/// the server's OCR reads it after upload.
Future<Uint8List> buildPdfLocally(List<PageImage> pages, int dpi) async {
  final doc = pw.Document(title: 'Scan', creator: 'Docsecure EDMS');
  for (final p in pages) {
    final image = pw.MemoryImage(p.bytes);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(p.width * 72 / dpi, p.height * 72 / dpi),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(image, fit: pw.BoxFit.fill),
      ),
    );
  }
  return doc.save();
}

/// The preview / page-correction step between scanning and adding the PDF
/// to the upload queue — NAPS2's page tools inside the app: rotate, crop,
/// deskew, trim borders, enhance, greyscale, black & white,
/// brightness/contrast, reorder (drag, move, reverse, interleave,
/// deinterleave), delete, scan more, undo and reset.
class ScanReview extends StatefulWidget {
  const ScanReview({
    super.key,
    required this.initialPages,
    required this.onScanMore,
    required this.onFinish,
    required this.onBack,
    required this.ocr,
    required this.onOcrChanged,
    required this.ocrLabel,
    required this.fileName,
  });

  final List<Uint8List> initialPages;

  /// Scans again with the same settings; returns the new page images, or
  /// null if nothing was scanned (the dialog shows its own error).
  final Future<List<Uint8List>?> Function() onScanMore;

  /// Builds the PDF from the pages, in order, and closes the dialog.
  final Future<void> Function(List<PageImage> pages) onFinish;

  /// Back to the scan settings (discards these pages).
  final VoidCallback onBack;

  final bool ocr;
  final ValueChanged<bool> onOcrChanged;
  final String ocrLabel;
  final TextEditingController fileName;

  @override
  State<ScanReview> createState() => _ScanReviewState();
}

class _ScanReviewState extends State<ScanReview> {
  List<ReviewPage> _pages = const [];
  final Set<int> _selected = {};
  int? _focusId;
  final List<List<ReviewPage>> _undo = [];
  String? _busy;
  String? _error;
  int _nextId = 1;
  late bool _ocr = widget.ocr;

  @override
  void initState() {
    super.initState();
    _addPages(widget.initialPages, select: false);
  }

  void _addPages(List<Uint8List> raw, {bool select = true}) {
    final added = <ReviewPage>[];
    for (final bytes in raw) {
      try {
        final size = pageSize(bytes);
        final image = (bytes: bytes, width: size.width, height: size.height);
        added.add(ReviewPage(id: _nextId++, image: image, original: image));
      } catch (_) {
        // An unreadable page image is skipped rather than failing the batch.
      }
    }
    setState(() {
      _pages = [..._pages, ...added];
      _focusId ??= added.firstOrNull?.id;
      if (select && added.isNotEmpty) {
        _selected
          ..clear()
          ..addAll(added.map((p) => p.id));
        _focusId = added.first.id;
      }
    });
  }

  ReviewPage? get _focus => _pages.where((p) => p.id == _focusId).firstOrNull;

  /// What the tools act on: the selection, else the page on screen.
  List<ReviewPage> get _targets {
    final sel = _pages.where((p) => _selected.contains(p.id)).toList();
    if (sel.isNotEmpty) return sel;
    final f = _focus;
    return f == null ? const [] : [f];
  }

  void _pushUndo() {
    _undo.add(List.of(_pages));
    if (_undo.length > 30) _undo.removeAt(0);
  }

  void _undoLast() {
    if (_undo.isEmpty) return;
    setState(() {
      _pages = _undo.removeLast();
      _selected.removeWhere((id) => !_pages.any((p) => p.id == id));
      if (!_pages.any((p) => p.id == _focusId)) _focusId = _pages.firstOrNull?.id;
    });
  }

  Future<void> _run(String label, PageOp op) async {
    final targets = _targets;
    if (targets.isEmpty || _busy != null) return;
    setState(() {
      _busy = '$label…';
      _error = null;
    });
    _pushUndo();
    try {
      var done = 0;
      for (final page in targets) {
        final next = await compute(applyPageOp, (page.image.bytes, op));
        if (!mounted) return;
        done++;
        setState(() {
          _pages = [for (final p in _pages) p.id == page.id ? p.withImage(next) : p];
          _busy = targets.length > 1 ? '$label… $done of ${targets.length}' : '$label…';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not apply "$label": $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _reorder(List<ReviewPage> Function(List<ReviewPage>) change) {
    if (_pages.length < 2) return;
    _pushUndo();
    setState(() => _pages = change(List.of(_pages)));
  }

  void _move(int delta) {
    final ids = _targets.map((p) => p.id).toSet();
    if (ids.isEmpty) return;
    _reorder((pages) {
      final order = delta < 0 ? List.generate(pages.length, (i) => i) : List.generate(pages.length, (i) => pages.length - 1 - i);
      for (final i in order) {
        final j = i + delta;
        if (!ids.contains(pages[i].id) || j < 0 || j >= pages.length || ids.contains(pages[j].id)) continue;
        final t = pages[i];
        pages[i] = pages[j];
        pages[j] = t;
      }
      return pages;
    });
  }

  void _delete() {
    final ids = _targets.map((p) => p.id).toSet();
    if (ids.isEmpty) return;
    _pushUndo();
    setState(() {
      final index = _pages.indexWhere((p) => ids.contains(p.id));
      _pages = _pages.where((p) => !ids.contains(p.id)).toList();
      _selected.clear();
      _focusId = _pages.isEmpty ? null : _pages[index.clamp(0, _pages.length - 1)].id;
    });
  }

  void _reset() {
    final ids = _targets.map((p) => p.id).toSet();
    if (ids.isEmpty) return;
    _pushUndo();
    setState(() => _pages = [for (final p in _pages) ids.contains(p.id) ? p.withImage(p.original) : p]);
  }

  void _tap(ReviewPage page) {
    final keys = HardwareKeyboard.instance;
    setState(() {
      if (keys.isControlPressed || keys.isMetaPressed) {
        if (!_selected.remove(page.id)) _selected.add(page.id);
      } else if (keys.isShiftPressed && _focusId != null) {
        final a = _pages.indexWhere((p) => p.id == _focusId);
        final b = _pages.indexWhere((p) => p.id == page.id);
        final lo = a < b ? a : b;
        final hi = a < b ? b : a;
        _selected.addAll([for (var i = lo; i <= hi; i++) _pages[i].id]);
      } else {
        _selected.clear();
      }
      _focusId = page.id;
    });
  }

  Future<void> _scanMore() async {
    setState(() {
      _busy = 'Scanning more pages…';
      _error = null;
    });
    try {
      final more = await widget.onScanMore();
      if (!mounted) return;
      if (more != null && more.isNotEmpty) {
        _pushUndo();
        _addPages(more);
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _crop() async {
    final page = _focus;
    if (page == null) return;
    final rect = await showDialog<Rect>(context: context, builder: (_) => _CropDialog(page: page.image));
    if (rect == null || !mounted) return;
    await _run('Cropping', CropOp(rect.left, rect.top, rect.right, rect.bottom));
  }

  Future<void> _adjust() async {
    final page = _focus;
    if (page == null) return;
    final values = await showDialog<({int brightness, int contrast})>(context: context, builder: (_) => _AdjustDialog(page: page.image));
    if (values == null || !mounted) return;
    await _run('Adjusting', AdjustOp(brightness: values.brightness, contrast: values.contrast));
  }

  Future<void> _finish() async {
    if (_pages.isEmpty) return;
    setState(() {
      _busy = _ocr ? 'Building a searchable PDF…' : 'Building the PDF…';
      _error = null;
    });
    try {
      await widget.onFinish([for (final p in _pages) p.image]);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final busy = _busy != null;
    final focus = _focus;
    final targetCount = _targets.length;

    Widget tool(IconData icon, String tip, VoidCallback? onTap) => IconButton(
      tooltip: tip,
      onPressed: busy ? null : onTap,
      icon: Icon(icon, size: 19),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      padding: EdgeInsets.zero,
    );
    Widget gap() => Container(width: 1, height: 22, color: tokens.line2, margin: const EdgeInsets.symmetric(horizontal: 4));
    final hasPages = _pages.isNotEmpty;
    final many = _pages.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toolbar — acts on the selected pages, or the page on screen.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: tokens.surf2, border: Border.all(color: tokens.line)),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: busy ? null : _scanMore,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 17),
                label: const Text('Scan more', style: TextStyle(fontSize: 12)),
              ),
              gap(),
              tool(Icons.rotate_left, 'Rotate left', hasPages ? () => _run('Rotating', const RotateOp(-1)) : null),
              tool(Icons.rotate_right, 'Rotate right', hasPages ? () => _run('Rotating', const RotateOp(1)) : null),
              tool(Icons.flip_camera_android_outlined, 'Turn upside down (180°)', hasPages ? () => _run('Rotating', const RotateOp(2)) : null),
              gap(),
              tool(Icons.crop, 'Crop…', focus != null ? _crop : null),
              tool(Icons.straighten, 'Deskew (straighten)', hasPages ? () => _run('Straightening', const DeskewOp()) : null),
              tool(Icons.crop_free, 'Trim dark edges and blank margins', hasPages ? () => _run('Trimming', const TrimOp()) : null),
              tool(Icons.auto_fix_high, 'Auto-correct (deskew, trim and enhance)', hasPages ? () => _run('Auto-correcting', const AutoCorrectOp()) : null),
              gap(),
              tool(Icons.brightness_6_outlined, 'Brightness / contrast…', focus != null ? _adjust : null),
              tool(Icons.contrast, 'Enhance (auto levels)', hasPages ? () => _run('Enhancing', const EnhanceOp()) : null),
              tool(Icons.filter_b_and_w_outlined, 'Greyscale', hasPages ? () => _run('Converting', const GreyscaleOp()) : null),
              tool(Icons.gradient, 'Black & white', hasPages ? () => _run('Converting', const BlackWhiteOp()) : null),
              gap(),
              tool(Icons.arrow_upward, 'Move up', many ? () => _move(-1) : null),
              tool(Icons.arrow_downward, 'Move down', many ? () => _move(1) : null),
              PopupMenuButton<String>(
                tooltip: 'Reorder pages',
                enabled: !busy && many,
                icon: const Icon(Icons.swap_vert, size: 19),
                onSelected: (v) => switch (v) {
                  'reverse' => _reorder((p) => p.reversed.toList()),
                  'interleave' => _reorder(interleave),
                  'interleave-rev' => _reorder(interleaveReversed),
                  'deinterleave' => _reorder(deinterleave),
                  _ => null,
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'reverse', child: Text('Reverse order')),
                  PopupMenuItem(value: 'interleave', child: Text('Interleave (fronts, then backs)')),
                  PopupMenuItem(value: 'interleave-rev', child: Text('Interleave — backs in reverse')),
                  PopupMenuItem(value: 'deinterleave', child: Text('Deinterleave (odd, then even)')),
                ],
              ),
              gap(),
              tool(Icons.select_all, 'Select all pages', many ? () => setState(() => _selected.addAll(_pages.map((p) => p.id))) : null),
              tool(Icons.restart_alt, 'Reset to as scanned', hasPages ? _reset : null),
              tool(Icons.undo, 'Undo', _undo.isNotEmpty ? _undoLast : null),
              tool(Icons.delete_outline, 'Delete', hasPages ? _delete : null),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Page strip: click / Ctrl / Shift to select, drag the handle to reorder.
              Container(
                width: 168,
                decoration: BoxDecoration(border: Border.all(color: tokens.line)),
                child: _pages.isEmpty
                    ? Center(child: Text('No pages', style: TextStyle(color: tokens.ink3)))
                    : ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        padding: const EdgeInsets.all(6),
                        itemCount: _pages.length,
                        onReorder: (from, to) => _reorder((pages) {
                          final p = pages.removeAt(from);
                          pages.insert(to > from ? to - 1 : to, p);
                          return pages;
                        }),
                        itemBuilder: (context, i) {
                          final p = _pages[i];
                          final focused = p.id == _focusId;
                          final selected = _selected.contains(p.id);
                          return Padding(
                            key: ValueKey(p.id),
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Material(
                              color: selected ? tokens.sel : Colors.transparent,
                              child: InkWell(
                                onTap: () => _tap(p),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(border: Border.all(color: focused ? tokens.acc : tokens.line2, width: focused ? 2 : 1)),
                                  child: Column(
                                    children: [
                                      AspectRatio(
                                        aspectRatio: p.image.width / p.image.height,
                                        child: Image.memory(p.image.bytes, cacheWidth: 260, gaplessPlayback: true, fit: BoxFit.contain),
                                      ),
                                      Row(
                                        children: [
                                          Text('${i + 1}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                                          const Spacer(),
                                          ReorderableDragStartListener(
                                            index: i,
                                            child: MouseRegion(
                                              cursor: SystemMouseCursors.grab,
                                              child: Icon(Icons.drag_indicator, size: 16, color: tokens.ink3),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  color: tokens.surf3,
                  child: focus == null
                      ? Center(child: Text('Scan pages to see them here.', style: TextStyle(color: tokens.ink3)))
                      : Stack(
                          children: [
                            Positioned.fill(
                              child: InteractiveViewer(
                                maxScale: 6,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 8)]),
                                      child: Image.memory(focus.image.bytes, gaplessPlayback: true, fit: BoxFit.contain),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 10,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                color: Colors.black.withValues(alpha: 0.55),
                                child: Text(
                                  'Page ${_pages.indexWhere((p) => p.id == focus.id) + 1} of ${_pages.length} · ${focus.image.width}×${focus.image.height}px',
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                _busy ??
                    (_error ??
                        (targetCount > 1
                            ? 'Tools apply to the $targetCount selected pages.'
                            : 'Tools apply to the page on screen. Ctrl/Shift-click to select several; drag ⠿ to reorder.')),
                style: TextStyle(fontSize: 11.5, color: _error != null && _busy == null ? tokens.bad : tokens.ink2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (busy) const Padding(padding: EdgeInsets.only(right: 10), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))),
            SizedBox(
              width: 220,
              child: TextField(
                controller: widget.fileName,
                enabled: !busy,
                style: const TextStyle(fontSize: 12.5),
                decoration: const InputDecoration(labelText: 'File name', suffixText: '.pdf', isDense: true),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: widget.ocrLabel,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _ocr,
                    onChanged: busy
                        ? null
                        : (v) {
                            setState(() => _ocr = v ?? false);
                            widget.onOcrChanged(_ocr);
                          },
                  ),
                  const Text('Searchable (OCR)', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(onPressed: busy ? null : widget.onBack, child: const Text('Back to scan settings')),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: busy || _pages.isEmpty ? null : _finish,
              icon: const Icon(Icons.check, size: 16),
              label: Text('Use ${_pages.length} page${_pages.length == 1 ? '' : 's'}'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Drag the frame (or its corners/edges) over the page; returns the crop as
/// fractions of the page.
class _CropDialog extends StatefulWidget {
  const _CropDialog({required this.page});

  final PageImage page;

  @override
  State<_CropDialog> createState() => _CropDialogState();
}

enum _Grip { move, tl, tr, bl, br, l, r, t, b }

class _CropDialogState extends State<_CropDialog> {
  Rect _rect = const Rect.fromLTRB(0.03, 0.03, 0.97, 0.97);

  void _drag(_Grip grip, Offset delta, Size box) {
    final dx = delta.dx / box.width;
    final dy = delta.dy / box.height;
    const min = 0.05;
    var l = _rect.left, t = _rect.top, r = _rect.right, b = _rect.bottom;
    switch (grip) {
      case _Grip.move:
        final w = r - l, h = b - t;
        l = (l + dx).clamp(0.0, 1.0 - w);
        t = (t + dy).clamp(0.0, 1.0 - h);
        r = l + w;
        b = t + h;
      case _Grip.tl:
        l = (l + dx).clamp(0.0, r - min);
        t = (t + dy).clamp(0.0, b - min);
      case _Grip.tr:
        r = (r + dx).clamp(l + min, 1.0);
        t = (t + dy).clamp(0.0, b - min);
      case _Grip.bl:
        l = (l + dx).clamp(0.0, r - min);
        b = (b + dy).clamp(t + min, 1.0);
      case _Grip.br:
        r = (r + dx).clamp(l + min, 1.0);
        b = (b + dy).clamp(t + min, 1.0);
      case _Grip.l:
        l = (l + dx).clamp(0.0, r - min);
      case _Grip.r:
        r = (r + dx).clamp(l + min, 1.0);
      case _Grip.t:
        t = (t + dy).clamp(0.0, b - min);
      case _Grip.b:
        b = (b + dy).clamp(t + min, 1.0);
    }
    setState(() => _rect = Rect.fromLTRB(l, t, r, b));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final page = widget.page;
    return AlertDialog(
      title: const Text('Crop page'),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 560,
        height: 600,
        child: LayoutBuilder(
          builder: (context, c) {
            final aspect = page.width / page.height;
            var w = c.maxWidth, h = c.maxWidth / aspect;
            if (h > c.maxHeight) {
              h = c.maxHeight;
              w = h * aspect;
            }
            final box = Size(w, h);
            final r = Rect.fromLTRB(_rect.left * w, _rect.top * h, _rect.right * w, _rect.bottom * h);

            Widget grip(_Grip g, double x, double y, MouseCursor cursor, {double size = 14}) => Positioned(
              left: x - size / 2,
              top: y - size / 2,
              child: MouseRegion(
                cursor: cursor,
                child: GestureDetector(
                  onPanUpdate: (d) => _drag(g, d.delta, box),
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: tokens.accD, width: 2)),
                  ),
                ),
              ),
            );

            return Center(
              child: SizedBox(
                width: w,
                height: h,
                child: Stack(
                  children: [
                    Positioned.fill(child: Image.memory(page.bytes, fit: BoxFit.fill, gaplessPlayback: true)),
                    // Shade what will be cut away.
                    Positioned.fill(child: CustomPaint(painter: _ShadePainter(r))),
                    Positioned.fromRect(
                      rect: r,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.move,
                        child: GestureDetector(
                          onPanUpdate: (d) => _drag(_Grip.move, d.delta, box),
                          child: Container(decoration: BoxDecoration(border: Border.all(color: tokens.acc, width: 2))),
                        ),
                      ),
                    ),
                    grip(_Grip.tl, r.left, r.top, SystemMouseCursors.resizeUpLeftDownRight),
                    grip(_Grip.tr, r.right, r.top, SystemMouseCursors.resizeUpRightDownLeft),
                    grip(_Grip.bl, r.left, r.bottom, SystemMouseCursors.resizeUpRightDownLeft),
                    grip(_Grip.br, r.right, r.bottom, SystemMouseCursors.resizeUpLeftDownRight),
                    grip(_Grip.l, r.left, r.center.dy, SystemMouseCursors.resizeLeftRight, size: 12),
                    grip(_Grip.r, r.right, r.center.dy, SystemMouseCursors.resizeLeftRight, size: 12),
                    grip(_Grip.t, r.center.dx, r.top, SystemMouseCursors.resizeUpDown, size: 12),
                    grip(_Grip.b, r.center.dx, r.bottom, SystemMouseCursors.resizeUpDown, size: 12),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => setState(() => _rect = const Rect.fromLTRB(0, 0, 1, 1)), child: const Text('Whole page')),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.of(context).pop(_rect), child: const Text('Crop')),
      ],
    );
  }
}

class _ShadePainter extends CustomPainter {
  _ShadePainter(this.keep);

  final Rect keep;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(keep);
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.45));
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.keep != keep;
}

/// Brightness / contrast with a live preview on a reduced copy of the page.
class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog({required this.page});

  final PageImage page;

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  PageImage? _small;
  Uint8List? _preview;
  double _brightness = 0;
  double _contrast = 0;

  @override
  void initState() {
    super.initState();
    compute(downscalePage, (widget.page.bytes, 700)).then((s) {
      if (mounted) setState(() => _small = s);
    });
  }

  Future<void> _refresh() async {
    final small = _small;
    if (small == null) return;
    final out = await compute(applyPageOp, (small.bytes, AdjustOp(brightness: _brightness.round(), contrast: _contrast.round())));
    if (mounted) setState(() => _preview = out.bytes);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _preview ?? _small?.bytes;
    return AlertDialog(
      title: const Text('Brightness and contrast'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 380,
              child: bytes == null ? const Center(child: CircularProgressIndicator()) : Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 80, child: Text('Brightness', style: TextStyle(fontSize: 12.5))),
                Expanded(
                  child: Slider(
                    value: _brightness,
                    min: -100,
                    max: 100,
                    divisions: 40,
                    label: _brightness.round().toString(),
                    onChanged: (v) => setState(() => _brightness = v),
                    onChangeEnd: (_) => _refresh(),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(width: 80, child: Text('Contrast', style: TextStyle(fontSize: 12.5))),
                Expanded(
                  child: Slider(
                    value: _contrast,
                    min: -100,
                    max: 100,
                    divisions: 40,
                    label: _contrast.round().toString(),
                    onChanged: (v) => setState(() => _contrast = v),
                    onChangeEnd: (_) => _refresh(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _brightness.round() == 0 && _contrast.round() == 0
              ? null
              : () => Navigator.of(context).pop((brightness: _brightness.round(), contrast: _contrast.round())),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
