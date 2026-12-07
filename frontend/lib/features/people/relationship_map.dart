import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/route_paths.dart';
import '../../core/theme/pspf_tokens.dart';
import '../../core/theme/ui_config.dart';
import 'people_graph.dart';

enum _Kind { group, user, department, client }

class _Node {
  _Node({required this.key, required this.kind, required this.id, required this.title, required this.subtitle, required this.count});

  final String key;
  final _Kind kind;
  final int id;
  final String title;
  final String subtitle;

  /// Linked records (documents owned / in the department / for the client).
  final int count;
}

class _Edge {
  const _Edge(this.from, this.to, this.label, {this.dashed = false});

  final String from;
  final String to;
  final String label;
  final bool dashed;
}

const _nodeW = 190.0;
const _nodeH = 50.0;
const _colGap = 120.0;
const _rowGap = 18.0;

/// A draw.io-style map of how the organisation fits together: groups ↔
/// users ↔ departments ↔ clients, with labelled connectors. Drag boxes to
/// rearrange, scroll/pinch to zoom, click a box to highlight its links and
/// open everything filed under it.
class RelationshipMap extends ConsumerStatefulWidget {
  const RelationshipMap({super.key, required this.graph});

  final PeopleGraph graph;

  @override
  ConsumerState<RelationshipMap> createState() => _RelationshipMapState();
}

class _RelationshipMapState extends ConsumerState<RelationshipMap> {
  final _positions = <String, Offset>{};
  final _controller = TransformationController();
  final _visible = {..._Kind.values};
  String? _selected;
  String _query = '';

  late List<_Node> _nodes;
  late List<_Edge> _edges;

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(RelationshipMap old) {
    super.didUpdateWidget(old);
    if (!identical(old.graph, widget.graph)) _build();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _build() {
    final g = widget.graph;
    _nodes = [
      for (final x in g.groups) _Node(key: 'g${x.id}', kind: _Kind.group, id: x.id, title: x.name, subtitle: '${x.memberIds.length} member${x.memberIds.length == 1 ? '' : 's'}', count: 0),
      for (final u in g.users)
        _Node(key: 'u${u.id}', kind: _Kind.user, id: u.id, title: u.name, subtitle: g.roleName(u.roleId) + (u.isActive ? '' : ' · inactive'), count: u.documentCount),
      for (final d in g.departments)
        _Node(key: 'd${d.id}', kind: _Kind.department, id: d.id, title: d.name, subtitle: '${d.userCount} people', count: d.documentCount),
      for (final c in g.clients) _Node(key: 'c${c.id}', kind: _Kind.client, id: c.id, title: c.name, subtitle: c.status, count: c.documentCount),
    ];
    _edges = [
      for (final x in g.groups)
        for (final m in x.memberIds) _Edge('g${x.id}', 'u$m', 'member'),
      for (final u in g.users)
        if (u.departmentId != null) _Edge('u${u.id}', 'd${u.departmentId}', 'works in'),
      for (final c in g.clients) ...[
        if (c.departmentId != null) _Edge('c${c.id}', 'd${c.departmentId}', 'owned by'),
        if (c.accountManagerId != null) _Edge('c${c.id}', 'u${c.accountManagerId}', 'account manager', dashed: true),
      ],
    ];
    _layout();
  }

  /// Columns, draw.io swim-lane style: Groups | People | Departments | Clients.
  /// People are ordered by department so links run mostly straight.
  void _layout() {
    final keep = Map.of(_positions);
    _positions.clear();
    double x = 40;
    void column(Iterable<_Node> nodes, {int sub = 1}) {
      final list = nodes.toList();
      if (list.isEmpty) return;
      final rows = (list.length / sub).ceil();
      for (var i = 0; i < list.length; i++) {
        final col = i ~/ rows;
        final row = i % rows;
        _positions[list[i].key] = keep[list[i].key] ?? Offset(x + col * (_nodeW + 30), 70 + row * (_nodeH + _rowGap));
      }
      x += sub * (_nodeW + 30) - 30 + _colGap;
    }

    final users = _nodes.where((n) => n.kind == _Kind.user).toList();
    final deptOf = {for (final u in widget.graph.users) 'u${u.id}': u.departmentId ?? 1 << 30};
    users.sort((a, b) => (deptOf[a.key]!).compareTo(deptOf[b.key]!));
    column(_nodes.where((n) => n.kind == _Kind.group));
    column(users, sub: users.length > 24 ? 2 : 1);
    column(_nodes.where((n) => n.kind == _Kind.department));
    column(_nodes.where((n) => n.kind == _Kind.client));
  }

  Size get _canvas {
    var w = 800.0, h = 500.0;
    for (final p in _positions.values) {
      w = math.max(w, p.dx + _nodeW + 80);
      h = math.max(h, p.dy + _nodeH + 80);
    }
    return Size(w, h);
  }

  Color _color(PspfTokens t, _Kind k) => switch (k) {
    _Kind.group => t.acc2,
    _Kind.user => t.accD,
    _Kind.department => t.ok,
    _Kind.client => t.warn,
  };

  IconData _icon(_Kind k) => switch (k) {
    _Kind.group => Icons.groups_outlined,
    _Kind.user => Icons.person_outline,
    _Kind.department => Icons.apartment_outlined,
    _Kind.client => Icons.business_outlined,
  };

  String _kindLabel(_Kind k) => switch (k) {
    _Kind.group => 'Groups',
    _Kind.user => 'People',
    _Kind.department => 'Departments',
    _Kind.client => 'Clients',
  };

  Set<String> _neighbours(String key) => {
    key,
    for (final e in _edges)
      if (e.from == key) e.to else if (e.to == key) e.from,
  };

  String? _recordsLink(_Node n) {
    final param = switch (n.kind) {
      _Kind.user => 'ownerId',
      _Kind.department => 'departmentId',
      _Kind.client => 'clientId',
      _Kind.group => null,
    };
    if (param == null) return null;
    final label = switch (n.kind) {
      _Kind.user => 'Owner: ${n.title}',
      _Kind.department => 'Department: ${n.title}',
      _ => 'Client: ${n.title}',
    };
    return Uri(path: RoutePaths.repository, queryParameters: {param: '${n.id}', 'label': label}).toString();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final shown = _nodes.where((n) => _visible.contains(n.kind)).toList();
    final shownKeys = {for (final n in shown) n.key};
    final focus = _selected == null ? null : _neighbours(_selected!);
    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty ? null : {for (final n in shown) if (n.title.toLowerCase().contains(q)) n.key};
    final selectedNode = _nodes.where((n) => n.key == _selected).firstOrNull;
    final canvas = _canvas;

    final toolbar = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final k in _Kind.values)
          if (k != _Kind.client || widget.graph.clients.isNotEmpty)
            FilterChip(
              avatar: Icon(_icon(k), size: 15, color: _color(tokens, k)),
              label: Text('${_kindLabel(k)} (${_nodes.where((n) => n.kind == k).length})'),
              selected: _visible.contains(k),
              onSelected: (v) => setState(() => v ? _visible.add(k) : _visible.remove(k)),
            ),
        SizedBox(
          width: 220,
          child: TextField(
            decoration: const InputDecoration(isDense: true, prefixIcon: Icon(Icons.search, size: 18), hintText: 'Find on map'),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        IconButton(tooltip: 'Zoom in', icon: const Icon(Icons.zoom_in), onPressed: () => _zoom(1.2)),
        IconButton(tooltip: 'Zoom out', icon: const Icon(Icons.zoom_out), onPressed: () => _zoom(1 / 1.2)),
        IconButton(tooltip: 'Fit', icon: const Icon(Icons.fit_screen_outlined), onPressed: () => setState(() => _controller.value = Matrix4.identity())),
        TextButton.icon(
          onPressed: () => setState(() {
            _positions.clear();
            _layout();
          }),
          icon: const Icon(Icons.auto_fix_high_outlined, size: 16),
          label: const Text('Tidy layout'),
        ),
      ],
    );

    final map = ClipRect(
      child: InteractiveViewer(
        transformationController: _controller,
        constrained: false,
        minScale: 0.25,
        maxScale: 2.5,
        boundaryMargin: const EdgeInsets.all(400),
        child: SizedBox(
          width: canvas.width,
          height: canvas.height,
          child: Stack(
            children: [
              // Dotted canvas, like draw.io.
              Positioned.fill(child: CustomPaint(painter: _GridPainter(tokens.line.withValues(alpha: 0.5)))),
              // Swim-lane titles.
              for (final k in _Kind.values)
                if (_visible.contains(k))
                  if (_nodes.where((n) => n.kind == k).map((n) => _positions[n.key]!).fold<Offset?>(null, (a, p) => a == null || p.dx < a.dx ? p : a) case final first?)
                    Positioned(
                      left: first.dx,
                      top: 30,
                      child: Text(_kindLabel(k).toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w800, color: _color(tokens, k))),
                    ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _EdgePainter(
                    edges: [for (final e in _edges) if (shownKeys.contains(e.from) && shownKeys.contains(e.to)) e],
                    positions: _positions,
                    focus: focus,
                    selected: _selected,
                    line: tokens.ink3,
                    highlight: tokens.acc,
                    labelBg: tokens.surf,
                    labelInk: tokens.ink2,
                  ),
                ),
              ),
              for (final n in shown)
                Positioned(
                  left: _positions[n.key]!.dx,
                  top: _positions[n.key]!.dy,
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = _selected == n.key ? null : n.key),
                    onPanUpdate: (d) => setState(() => _positions[n.key] = _positions[n.key]! + d.delta),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.move,
                      child: Opacity(
                        opacity: focus == null || focus.contains(n.key) ? 1 : 0.25,
                        child: _NodeBox(
                          node: n,
                          color: _color(tokens, n.kind),
                          icon: _icon(n.kind),
                          selected: _selected == n.key,
                          match: matches?.contains(n.key) ?? false,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: tokens.paper, borderRadius: context.ui.cardRadius, border: context.ui.cardBorder(tokens.line)),
            child: Stack(
              children: [
                Positioned.fill(child: map),
                if (selectedNode != null)
                  Positioned(
                    right: 12,
                    top: 12,
                    width: 280,
                    child: _NodeDetails(
                      node: selectedNode,
                      color: _color(tokens, selectedNode.kind),
                      icon: _icon(selectedNode.kind),
                      links: [
                        for (final e in _edges)
                          if (e.from == selectedNode.key || e.to == selectedNode.key)
                            (e.label, _nodes.firstWhere((n) => n.key == (e.from == selectedNode.key ? e.to : e.from)).title),
                      ],
                      recordsLink: _recordsLink(selectedNode),
                      onClose: () => setState(() => _selected = null),
                    ),
                  ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Text('Drag boxes to rearrange · scroll or pinch to zoom · click a box to trace its links',
                      style: TextStyle(fontSize: 11, color: tokens.ink3)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _zoom(double factor) {
    final m = _controller.value.clone()..scaleByDouble(factor, factor, 1, 1);
    setState(() => _controller.value = m);
  }
}

class _NodeBox extends StatelessWidget {
  const _NodeBox({required this.node, required this.color, required this.icon, required this.selected, required this.match});

  final _Node node;
  final Color color;
  final IconData icon;
  final bool selected;
  final bool match;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: _nodeW,
      height: _nodeH,
      decoration: BoxDecoration(
        color: tokens.surf,
        borderRadius: BorderRadius.circular(node.kind == _Kind.department ? 2 : 8),
        border: Border.all(color: selected || match ? tokens.acc : color.withValues(alpha: 0.7), width: selected || match ? 2.5 : 1.2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: selected ? 0.18 : 0.06), blurRadius: selected ? 10 : 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(width: 5, decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(left: Radius.circular(6)))),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(node.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                Text(node.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: tokens.ink2)),
              ],
            ),
          ),
          if (node.count > 0)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Text('${node.count}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
            ),
        ],
      ),
    );
  }
}

class _NodeDetails extends StatelessWidget {
  const _NodeDetails({required this.node, required this.color, required this.icon, required this.links, required this.recordsLink, required this.onClose});

  final _Node node;
  final Color color;
  final IconData icon;
  final List<(String, String)> links;
  final String? recordsLink;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      elevation: 6,
      color: tokens.surf,
      borderRadius: context.ui.cardRadius,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: color, width: 3))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(child: Text(node.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                InkWell(onTap: onClose, child: Icon(Icons.close, size: 16, color: tokens.ink3)),
              ],
            ),
            Text(node.subtitle, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
            const SizedBox(height: 8),
            Text('${links.length} connection${links.length == 1 ? '' : 's'}', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final l in links)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('${l.$1} → ${l.$2}', style: const TextStyle(fontSize: 11.5), overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
            if (recordsLink != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => context.go(recordsLink!),
                  icon: const Icon(Icons.folder_open_outlined, size: 16),
                  label: Text('Open ${node.count} linked record${node.count == 1 ? '' : 's'}'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (double x = 0; x < size.width; x += 20) {
      for (double y = 0; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), 0.8, p);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}

/// Orthogonal-ish bezier connectors with arrowheads and mid-point labels.
class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.edges,
    required this.positions,
    required this.focus,
    required this.selected,
    required this.line,
    required this.highlight,
    required this.labelBg,
    required this.labelInk,
  });

  final List<_Edge> edges;
  final Map<String, Offset> positions;
  final Set<String>? focus;
  final String? selected;
  final Color line;
  final Color highlight;
  final Color labelBg;
  final Color labelInk;

  @override
  void paint(Canvas canvas, Size size) {
    for (final e in edges) {
      final a = positions[e.from];
      final b = positions[e.to];
      if (a == null || b == null) continue;
      final hot = selected != null && (e.from == selected || e.to == selected);
      final dim = focus != null && !hot;
      final leftToRight = a.dx <= b.dx;
      final start = Offset(leftToRight ? a.dx + _nodeW : a.dx, a.dy + _nodeH / 2);
      final end = Offset(leftToRight ? b.dx : b.dx + _nodeW, b.dy + _nodeH / 2);
      final bend = math.max(40.0, (end.dx - start.dx).abs() / 2);
      final c1 = Offset(start.dx + (leftToRight ? bend : -bend), start.dy);
      final c2 = Offset(end.dx + (leftToRight ? -bend : bend), end.dy);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hot ? 2.2 : 1.1
        ..color = (hot ? highlight : line).withValues(alpha: dim ? 0.12 : (hot ? 1 : 0.55));
      if (e.dashed) {
        for (final m in path.computeMetrics()) {
          for (double d = 0; d < m.length; d += 9) {
            canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
          }
        }
      } else {
        canvas.drawPath(path, paint);
      }
      // Arrowhead at the target.
      final dir = leftToRight ? 1.0 : -1.0;
      final head = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(end.dx - 7 * dir, end.dy - 4)
        ..lineTo(end.dx - 7 * dir, end.dy + 4)
        ..close();
      canvas.drawPath(head, Paint()..color = paint.color);
      if (hot) {
        final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final tp = TextPainter(
          text: TextSpan(text: e.label, style: TextStyle(fontSize: 10, color: labelInk, fontWeight: FontWeight.w600)),
          textDirection: TextDirection.ltr,
        )..layout();
        final r = Rect.fromCenter(center: mid, width: tp.width + 8, height: tp.height + 4);
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = labelBg);
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()
          ..style = PaintingStyle.stroke
          ..color = highlight.withValues(alpha: 0.6));
        tp.paint(canvas, r.topLeft + const Offset(4, 2));
      }
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => true;
}
