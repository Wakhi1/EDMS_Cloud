import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_carbon/flutter_carbon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/resources/search_api.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/auth/module_access.dart';
import '../../../core/navigation/nav_item.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/theme/ui_config.dart';
import '../../../core/widgets/status_chip.dart';
import '../../repository/providers/repository_providers.dart';

/// Opens the global search from anywhere (Ctrl+K / ⌘K) — the app bar's
/// field listens for this, and on narrow screens it opens [GlobalSearchDialog].
final globalSearchRequestProvider = StateProvider<int>((ref) => 0);

/// One selectable suggestion row.
sealed class _Suggestion {
  const _Suggestion();
}

class _RecordSuggestion extends _Suggestion {
  const _RecordSuggestion(this.record);
  final QuickRecord record;
}

class _FolderSuggestion extends _Suggestion {
  const _FolderSuggestion(this.folder);
  final QuickFolder folder;
}

class _PageSuggestion extends _Suggestion {
  const _PageSuggestion(this.item);
  final NavItem item;
}

class _SearchAllSuggestion extends _Suggestion {
  const _SearchAllSuggestion();
}

/// The header search: live suggestions as you type (records by number,
/// title, member or content; folders; app pages you can open), arrow keys
/// to move, Enter to open, Esc to close. Enter with nothing highlighted —
/// or "Search all records" — opens the full Search screen for the query.
///
/// Suggestions come from GET /api/search/quick, which applies the same
/// role and record-level access rules as the Repository, so the box never
/// reveals records the user can't open.
///
/// [inline] renders the results under the field (used in the full-width
/// dialog on narrow screens) instead of in a floating dropdown.
class GlobalSearchField extends ConsumerStatefulWidget {
  const GlobalSearchField({super.key, this.inline = false, this.autofocus = false, this.onNavigate});

  final bool inline;
  final bool autofocus;

  /// Called after a suggestion opens something — the dialog uses it to close itself.
  final VoidCallback? onNavigate;

  @override
  ConsumerState<GlobalSearchField> createState() => _GlobalSearchFieldState();
}

class _GlobalSearchFieldState extends ConsumerState<GlobalSearchField> {
  final _controller = TextEditingController();
  late final _focus = FocusNode(onKeyEvent: _onKey);
  final _overlay = OverlayPortalController();
  final _link = LayerLink();
  Timer? _debounce;
  int _requestSeq = 0;

  QuickResults? _results;
  bool _loading = false;
  String? _error;
  int _highlight = -1;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus && _controller.text.trim().isNotEmpty) {
        _show();
      } else if (!_focus.hasFocus) {
        // Let a click on a suggestion land before the dropdown disappears.
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted && !_focus.hasFocus) _hide();
        });
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show() {
    if (!widget.inline && !_overlay.isShowing) _overlay.show();
  }

  void _hide() {
    if (!widget.inline && _overlay.isShowing) _overlay.hide();
  }

  void _onChanged(String value) {
    final q = value.trim();
    _debounce?.cancel();
    setState(() {
      _highlight = -1;
      _error = null;
    });
    if (q.isEmpty) {
      setState(() => _results = null);
      _hide();
      return;
    }
    _show();
    if (q.length < 2) {
      setState(() => _results = null);
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 220), () => _fetch(q));
  }

  Future<void> _fetch(String q) async {
    final seq = ++_requestSeq;
    try {
      final results = await ref.read(searchApiProvider).quick(q);
      // A slower, older request must never overwrite newer results.
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _loading = false;
        _error = 'Suggestions unavailable — press Enter to search';
      });
    }
  }

  /// App pages whose name matches, limited to what this role is allowed to open.
  List<NavItem> _pages(String q) {
    final role = ref.read(currentUserProvider)?.role;
    final lower = q.toLowerCase();
    return [
      for (final group in kNavGroups)
        for (final item in group.items)
          if (item.label.toLowerCase().contains(lower) &&
              (item.moduleKey == null || role == null || (kModuleAllowedRoles[item.moduleKey]?.contains(role) ?? true)))
            item,
    ].take(3).toList();
  }

  List<_Suggestion> _suggestions() {
    final q = _controller.text.trim();
    if (q.isEmpty) return const [];
    final results = _results;
    return [
      if (results != null) ...results.records.map(_RecordSuggestion.new),
      if (results != null) ...results.folders.map(_FolderSuggestion.new),
      ..._pages(q).map(_PageSuggestion.new),
      const _SearchAllSuggestion(),
    ];
  }

  void _open(_Suggestion s) {
    final q = _controller.text.trim();
    final String target;
    switch (s) {
      case _RecordSuggestion(:final record):
        target = RoutePaths.viewerFor('${record.id}');
      case _FolderSuggestion(:final folder):
        ref.read(repositoryFiltersProvider.notifier).state = RepositoryFilters(folderId: folder.id);
        target = RoutePaths.repository;
      case _PageSuggestion(:final item):
        target = item.path;
      case _SearchAllSuggestion():
        if (q.isEmpty) return;
        target = '${RoutePaths.search}?q=${Uri.encodeQueryComponent(q)}';
    }
    // Grab the router first: in the dialog, onNavigate closes it and this
    // widget's context goes with it.
    final router = GoRouter.of(context);
    _controller.clear();
    setState(() {
      _results = null;
      _highlight = -1;
    });
    _hide();
    _focus.unfocus();
    widget.onNavigate?.call();
    router.go(target);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final items = _suggestions();
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown && items.isNotEmpty) {
      _show();
      setState(() => _highlight = (_highlight + 1) % items.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && items.isNotEmpty) {
      setState(() => _highlight = _highlight <= 0 ? items.length - 1 : _highlight - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      if (_controller.text.trim().isEmpty) return KeyEventResult.handled;
      _open(_highlight >= 0 && _highlight < items.length ? items[_highlight] : const _SearchAllSuggestion());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_controller.text.isNotEmpty) {
        _controller.clear();
        _onChanged('');
      } else {
        _focus.unfocus();
        widget.onNavigate?.call();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    ref.listen(globalSearchRequestProvider, (_, _) {
      _focus.requestFocus();
      _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    });

    // In the (usually dark) Carbon header the idle field is a translucent
    // ghost over the bar; it turns into a normal light field on focus.
    final ui = context.ui;
    final ghost = !widget.inline && !_focus.hasFocus && tokens.bar.computeLuminance() < 0.3;
    final idleInk = ghost ? tokens.barInk.withValues(alpha: 0.7) : tokens.ink3;
    final field = SizedBox(
      height: widget.inline ? ui.inputHeight.clamp(32, 48) : (ui.d('headerHeight') - 12).clamp(30, 48),
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        onChanged: _onChanged,
        style: TextStyle(fontSize: 14, color: ghost ? tokens.barInk : tokens.ink),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: ghost ? tokens.barInk.withValues(alpha: 0.10) : (_focus.hasFocus ? tokens.surf : tokens.surf2),
          hoverColor: ghost ? tokens.barInk.withValues(alpha: 0.16) : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          hintText: 'Search records, members, folders, pages…',
          hintStyle: TextStyle(fontSize: 14, color: idleInk),
          prefixIcon: _loading
              ? Padding(
                  padding: const EdgeInsets.all(11),
                  child: SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 1.6, color: tokens.ink3)),
                )
              : Icon(ui.carbonIcons ? CarbonIcons.search : PhosphorIconsRegular.magnifyingGlass, size: 16, color: _focus.hasFocus ? tokens.accD : idleInk),
          prefixIconConstraints: const BoxConstraints(minWidth: 34),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear',
                  icon: Icon(PhosphorIconsRegular.x, size: 13, color: tokens.ink3),
                  onPressed: () {
                    _controller.clear();
                    _onChanged('');
                    _focus.requestFocus();
                  },
                )
              : (!widget.inline && !_focus.hasFocus ? const _ShortcutHint() : null),
          suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 20),
          enabledBorder: OutlineInputBorder(
            borderRadius: ui.inputRadius,
            borderSide: BorderSide(color: ghost ? Colors.transparent : tokens.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: ui.inputRadius,
            borderSide: BorderSide(color: tokens.acc, width: 2),
          ),
        ),
      ),
    );

    if (widget.inline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field,
          if (_controller.text.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Flexible(child: _resultsList(context, scrollable: true)),
          ],
        ],
      );
    }

    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _overlay,
        overlayChildBuilder: (context) => Positioned(
          width: 520,
          child: CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomLeft,
            offset: const Offset(0, 4),
            child: TextFieldTapRegion(
              child: Material(
                elevation: 10,
                color: tokens.surf,
                shadowColor: Colors.black38,
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 460),
                  decoration: BoxDecoration(border: Border.all(color: tokens.line2)),
                  child: _resultsList(context, scrollable: true),
                ),
              ),
            ),
          ),
        ),
        child: field,
      ),
    );
  }

  Widget _resultsList(BuildContext context, {required bool scrollable}) {
    final tokens = context.tokens;
    final q = _controller.text.trim();
    final items = _suggestions();
    final results = _results;
    final records = results?.records ?? const [];
    final folders = results?.folders ?? const [];
    final pages = items.whereType<_PageSuggestion>().toList();
    var index = 0;

    Widget header(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Text(
        label,
        style: TextStyle(fontSize: 9.5, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: tokens.ink3),
      ),
    );

    Widget row(int i, {required Widget leading, required Widget title, Widget? subtitle, Widget? trailing}) {
      final selected = i == _highlight;
      return MouseRegion(
        onEnter: (_) => setState(() => _highlight = i),
        child: InkWell(
          onTap: () => _open(items[i]),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
            decoration: BoxDecoration(
              color: selected ? tokens.sel : null,
              border: Border(left: BorderSide(color: selected ? tokens.acc : Colors.transparent, width: 3)),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, ?subtitle],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
        ),
      );
    }

    final children = <Widget>[
      if (q.length < 2)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Text('Keep typing to search records…', style: TextStyle(fontSize: 12, color: tokens.ink3)),
        ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Text(_error!, style: TextStyle(fontSize: 12, color: tokens.bad)),
        ),
      if (records.isNotEmpty) header('RECORDS'),
      for (final r in records)
        row(
          index++,
          leading: Icon(PhosphorIconsDuotone.fileText, size: 18, color: tokens.accD),
          title: _Highlighted(text: r.title, query: q, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${r.recordNo} · ${r.documentType} · ${r.folderPath}${r.matchedOn == 'content' ? ' · found in document text' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: tokens.ink3),
          ),
          trailing: StatusChip.forDocumentStatus(r.status),
        ),
      if (folders.isNotEmpty) header('FOLDERS'),
      for (final f in folders)
        row(
          index++,
          leading: Icon(PhosphorIconsDuotone.folderSimple, size: 18, color: tokens.warn),
          title: _Highlighted(text: f.name, query: q, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          subtitle: Text('${f.path} · ${f.documents} record${f.documents == 1 ? '' : 's'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
        ),
      if (pages.isNotEmpty) header('GO TO'),
      for (final p in pages)
        row(
          index++,
          leading: Icon(p.item.icon, size: 18, color: tokens.ink2),
          title: Text(p.item.label, style: const TextStyle(fontSize: 12.5)),
        ),
      if (q.length >= 2 && !_loading && _error == null && records.isEmpty && folders.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
          child: Text('No records or folders match "$q".', style: TextStyle(fontSize: 12, color: tokens.ink2)),
        ),
      Container(
        margin: const EdgeInsets.only(top: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: tokens.line)),
        ),
        child: row(
          index++,
          leading: Icon(PhosphorIconsRegular.magnifyingGlassPlus, size: 17, color: tokens.accD),
          title: Text.rich(
            TextSpan(
              text: 'Search all records for ',
              style: TextStyle(fontSize: 12.5, color: tokens.ink2),
              children: [
                TextSpan(
                  text: '"$q"',
                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.ink),
                ),
              ],
            ),
          ),
          trailing: const _KeyCap('Enter'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            const _KeyCap('↑↓'),
            Text(' move   ', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
            const _KeyCap('Enter'),
            Text(' open   ', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
            const _KeyCap('Esc'),
            Text(' close', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
          ],
        ),
      ),
    ];

    return ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 2), physics: scrollable ? null : const NeverScrollableScrollPhysics(), children: children);
  }
}

/// [text] with the parts matching [query] in bold accent.
class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.text, required this.query, required this.style});

  final String text;
  final String query;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final q = query.toLowerCase();
    final lower = text.toLowerCase();
    if (q.isEmpty || !lower.contains(q)) return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final i = lower.indexOf(q, start);
      if (i < 0) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (i > start) spans.add(TextSpan(text: text.substring(start, i)));
      spans.add(TextSpan(text: text.substring(i, i + q.length), style: TextStyle(color: context.tokens.accD, backgroundColor: context.tokens.accT)));
      start = i + q.length;
    }
    return Text.rich(TextSpan(style: style, children: spans), maxLines: 1, overflow: TextOverflow.ellipsis);
  }
}

class _KeyCap extends StatelessWidget {
  const _KeyCap(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: tokens.surf2,
        border: Border.all(color: tokens.line2),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: tokens.ink2),
      ),
    );
  }
}

class _ShortcutHint extends StatelessWidget {
  const _ShortcutHint();

  @override
  Widget build(BuildContext context) {
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(mainAxisSize: MainAxisSize.min, children: [_KeyCap(mac ? '⌘K' : 'Ctrl K')]),
    );
  }
}

/// Ctrl+K / ⌘K from anywhere in the app: focuses the header search on wide
/// screens ([wide]) or opens [GlobalSearchDialog] otherwise. A global
/// keyboard handler rather than Shortcuts, so it works whatever has focus.
class GlobalSearchShortcut extends ConsumerStatefulWidget {
  const GlobalSearchShortcut({super.key, required this.wide, required this.child});

  final bool wide;
  final Widget child;

  @override
  ConsumerState<GlobalSearchShortcut> createState() => _GlobalSearchShortcutState();
}

class _GlobalSearchShortcutState extends ConsumerState<GlobalSearchShortcut> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyK) return false;
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isControlPressed && !keyboard.isMetaPressed) return false;
    // Only when this page is on top (not under a dialog).
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    if (widget.wide) {
      ref.read(globalSearchRequestProvider.notifier).state++;
    } else {
      GlobalSearchDialog.show(context);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Full-width search for tablet/phone widths, where the app bar has no room
/// for the field: same suggestions and keyboard handling, rendered inline.
class GlobalSearchDialog extends StatelessWidget {
  const GlobalSearchDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(context: context, builder: (_) => const GlobalSearchDialog());
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(12, 56, 12, 24),
      shape: const RoundedRectangleBorder(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: GlobalSearchField(inline: true, autofocus: true, onNavigate: () => Navigator.of(context).maybePop()),
        ),
      ),
    );
  }
}
