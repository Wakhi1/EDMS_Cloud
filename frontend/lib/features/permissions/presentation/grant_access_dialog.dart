import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/access/access.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../users/providers/users_providers.dart';

const kPermissionLevels = <String>['view', 'comment', 'edit', 'approve', 'full_control', 'custom'];

/// What each level allows, used when the server's metadata isn't loaded.
const kDefaultLevelCapabilities = <String, List<String>>{
  'view': ['view', 'preview', 'download', 'print'],
  'comment': ['view', 'preview', 'download', 'print', 'comment'],
  'edit': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move'],
  'approve': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'approve'],
  'full_control': [
    'view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'approve', 'delete', 'share', 'manage_access',
  ],
};

/// Ready-made capability sets for the "Custom" level.
const _presets = <String, List<String>>{
  'Read-only, no download': ['view', 'preview'],
  'Read & comment, no download': ['view', 'preview', 'comment'],
  'Reviewer (no download / print)': ['view', 'preview', 'comment', 'approve'],
  'Contributor, no delete': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version'],
};

typedef GrantResult = ({String principalType, int principalId, String permissionLevel, List<String>? capabilities});

/// Grants a new ACL entry: user or group + a level, or "Custom" with an
/// exact set of capabilities (e.g. view and preview but no download or
/// print). Returns the choice; the caller calls `grant()`.
///
/// A grant on a document replaces whatever the same person inherits from
/// the folder — so a record can be locked down inside an open folder.
class GrantAccessDialog extends ConsumerStatefulWidget {
  const GrantAccessDialog({super.key, this.targetType = 'document'});

  final String targetType;

  @override
  ConsumerState<GrantAccessDialog> createState() => _GrantAccessDialogState();
}

class _GrantAccessDialogState extends ConsumerState<GrantAccessDialog> {
  String _principalType = 'user';
  int? _principalId;
  String _permissionLevel = 'view';
  final Set<String> _custom = {'view', 'preview'};

  List<String> _levelCaps(AccessMeta? meta, String level) => meta?.levelCapabilities[level] ?? kDefaultLevelCapabilities[level] ?? const [];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final usersAsync = ref.watch(usersListProvider);
    final groupsAsync = ref.watch(groupsListProvider);
    final meta = ref.watch(accessMetaProvider).valueOrNull;
    final capabilities = meta?.capabilities ?? kCapabilityLabels.keys.toList();
    final custom = _permissionLevel == 'custom';
    final effective = custom ? _custom : _levelCaps(meta, _permissionLevel).toSet();

    return AlertDialog(
      title: const Text('Grant access'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'user', label: Text('User'), icon: Icon(Icons.person_outline, size: 16)),
                  ButtonSegment(value: 'group', label: Text('Group'), icon: Icon(Icons.groups_outlined, size: 16)),
                ],
                selected: {_principalType},
                onSelectionChanged: (s) => setState(() {
                  _principalType = s.first;
                  _principalId = null;
                }),
              ),
              const SizedBox(height: 12),
              if (_principalType == 'user')
                usersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('$e'),
                  data: (users) => DropdownButtonFormField<int>(
                    initialValue: _principalId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'User'),
                    items: [
                      for (final u in users)
                        DropdownMenuItem(value: u.id, child: Text('${u.fullName} · ${u.roleName}', overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _principalId = v),
                  ),
                )
              else
                groupsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('$e'),
                  data: (groups) => DropdownButtonFormField<int>(
                    initialValue: _principalId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Group'),
                    items: [for (final g in groups) DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() => _principalId = v),
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _permissionLevel,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Access level'),
                items: [
                  for (final l in kPermissionLevels)
                    DropdownMenuItem(value: l, child: Text(l == 'custom' ? 'Custom (choose exactly what is allowed)' : _title(l))),
                ],
                onChanged: (v) => setState(() => _permissionLevel = v ?? _permissionLevel),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(custom ? 'ALLOWED' : 'THIS LEVEL ALLOWS', style: Theme.of(context).textTheme.labelSmall),
                  const Spacer(),
                  if (custom)
                    PopupMenuButton<List<String>>(
                      tooltip: 'Presets',
                      onSelected: (caps) => setState(() => _custom
                        ..clear()
                        ..addAll(caps)),
                      itemBuilder: (_) => [for (final p in _presets.entries) PopupMenuItem(value: p.value, child: Text(p.key))],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_outlined, size: 15, color: tokens.acc),
                          const SizedBox(width: 4),
                          Text('Presets', style: TextStyle(color: tokens.acc, fontWeight: FontWeight.w600, fontSize: 12.5)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth >= 480 ? (c.maxWidth - 8) / 2 : c.maxWidth;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      for (final cap in capabilities)
                        SizedBox(
                          width: w,
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: effective.contains(cap),
                            onChanged: !custom || cap == 'view'
                                ? null
                                : (v) => setState(() => v == true ? _custom.add(cap) : _custom.remove(cap)),
                            title: Text(kCapabilityLabels[cap]?.$1 ?? cap, style: const TextStyle(fontSize: 12.5)),
                            subtitle: Text(kCapabilityLabels[cap]?.$2 ?? '', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                color: tokens.info.withValues(alpha: 0.08),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 14, color: tokens.info),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.targetType == 'document'
                            ? 'A grant on this record replaces what the person inherits from its folder. Role permissions still apply on top '
                                  '(e.g. a role without "Export" can never download).'
                            : 'Applies to this folder, its sub-folders and their records, unless a record has its own grant.',
                        style: TextStyle(fontSize: 11, color: tokens.ink2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _principalId == null
              ? null
              : () => Navigator.of(context).pop<GrantResult>((
                  principalType: _principalType,
                  principalId: _principalId!,
                  permissionLevel: _permissionLevel,
                  capabilities: custom ? capabilities.where(_custom.contains).toList() : null,
                )),
          child: const Text('Grant'),
        ),
      ],
    );
  }

  static String _title(String level) => switch (level) {
    'full_control' => 'Full control',
    _ => '${level[0].toUpperCase()}${level.substring(1)}',
  };
}

/// "View, Preview, Comment" for an ACL row (custom grants list exactly what
/// they allow; level grants their level's set).
String describeGrant(String level, String? capabilities) {
  final caps = capabilities != null && capabilities.isNotEmpty
      ? capabilities.split(',').map((c) => c.trim()).toList()
      : (kDefaultLevelCapabilities[level] ?? const <String>[]);
  return caps.map((c) => kCapabilityLabels[c]?.$1 ?? c).join(', ');
}
