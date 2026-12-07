import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';

/// One tile of a [StatGrid].
class StatItem {
  const StatItem(this.icon, this.label, this.value, {this.color, this.onTap, this.tooltip});

  final IconData icon;
  final String label;

  /// Already formatted ("12", "…", "3.4 GB").
  final String value;
  final Color? color;

  /// Drill-down (e.g. filter the list below to just these rows).
  final VoidCallback? onTap;
  final String? tooltip;
}

/// The strip of summary tiles at the top of every page — same look as the
/// Repository's: one bordered card, tiles separated by hairlines, wrapping
/// to 4 / 2 per row on narrower windows.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.items});

  final List<StatItem> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      clipBehavior: context.ui.cardClip,
      decoration: BoxDecoration(borderRadius: context.ui.cardRadius, color: tokens.surf, border: context.ui.cardBorder(tokens.line)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final perRow = constraints.maxWidth >= 140.0 * items.length ? items.length : (constraints.maxWidth >= 520 ? 4 : 2);
          final cellWidth = (constraints.maxWidth - 0.5) / perRow;
          return Wrap(
            children: [
              for (var i = 0; i < items.length; i++)
                SizedBox(
                  width: cellWidth,
                  child: _StatTile(item: items[i], lastInRow: i % perRow == perRow - 1, firstRow: i < perRow),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.item, required this.lastInRow, required this.firstRow});

  final StatItem item;
  final bool lastInRow;
  final bool firstRow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = item.color ?? tokens.accD;
    Widget tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        border: Border(
          right: lastInRow ? BorderSide.none : BorderSide(color: tokens.line),
          top: firstRow ? BorderSide.none : BorderSide(color: tokens.line),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            color: color.withValues(alpha: 0.1),
            child: Icon(item.icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.15)),
                Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: tokens.ink2)),
              ],
            ),
          ),
          if (item.onTap != null) Icon(Icons.chevron_right, size: 16, color: tokens.ink3),
        ],
      ),
    );
    if (item.onTap != null) tile = InkWell(onTap: item.onTap, child: tile);
    if (item.tooltip != null) tile = Tooltip(message: item.tooltip!, child: tile);
    return tile;
  }
}

enum CollectionView { table, grid }

/// Remembers each page's list/grid choice for the session.
final collectionViewProvider = StateProvider.family<CollectionView, String>((ref, page) => CollectionView.table);

/// Table ↔ grid switch, keyed per page.
class CollectionViewToggle extends ConsumerWidget {
  const CollectionViewToggle({super.key, required this.page});

  final String page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(collectionViewProvider(page));
    return SegmentedButton<CollectionView>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: const [
        ButtonSegment(value: CollectionView.table, icon: Icon(Icons.view_list_outlined, size: 16), tooltip: 'Table'),
        ButtonSegment(value: CollectionView.grid, icon: Icon(Icons.grid_view_outlined, size: 16), tooltip: 'Grid'),
      ],
      selected: {view},
      onSelectionChanged: (s) => ref.read(collectionViewProvider(page).notifier).state = s.first,
    );
  }
}

/// A card for grid views: title, subtitle, a few label/value facts and
/// optional trailing actions. Keeps every module's grid consistent.
class EntityCard extends StatelessWidget {
  const EntityCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.facts = const [],
    this.badges = const [],
    this.actions = const [],
    this.onTap,
    this.accent,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<(String, String)> facts;
  final List<Widget> badges;
  final List<Widget> actions;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surf,
      shape: RoundedRectangleBorder(borderRadius: context.ui.cardRadius, side: BorderSide(color: tokens.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: accent == null ? null : BoxDecoration(border: Border(top: BorderSide(color: accent!, width: 3))),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 10)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        if (subtitle != null)
                          Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
              if (badges.isNotEmpty) ...[const SizedBox(height: 8), Wrap(spacing: 6, runSpacing: 4, children: badges)],
              if (facts.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final f in facts)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        SizedBox(width: 92, child: Text(f.$1, style: TextStyle(fontSize: 11, color: tokens.ink3))),
                        Expanded(child: Text(f.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5))),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Responsive grid of [EntityCard]s (or anything) for grid views.
class EntityGrid extends StatelessWidget {
  const EntityGrid({super.key, required this.children, this.minTileWidth = 260, this.tileHeight = 150, this.shrinkWrap = false});

  final List<Widget> children;
  final double minTileWidth;
  final double tileHeight;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: minTileWidth * 1.4, mainAxisExtent: tileHeight, crossAxisSpacing: 10, mainAxisSpacing: 10),
      children: children,
    );
  }
}

/// Small rounded label (role, status, scope…).
class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key, this.color, this.icon});

  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.tokens.ink2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: context.ui.radius('radiusChip')),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 11, color: c), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: c)),
        ],
      ),
    );
  }
}
