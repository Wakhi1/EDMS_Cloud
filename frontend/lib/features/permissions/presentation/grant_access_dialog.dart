import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/access/access.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../departments/providers/departments_providers.dart';
import '../../users/providers/users_providers.dart';

const kPermissionLevels = <String>['view', 'comment', 'edit', 'approve', 'full_control', 'custom'];

/// What each level allows, used when the server's metadata isn't loaded.
const kDefaultLevelCapabilities = <String, List<String>>{
  'view': ['view', 'preview', 'download', 'print'],
  'comment': ['view', 'preview', 'download', 'print', 'comment'],
  'edit': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move'],
  'approve': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'approve'],
  'full_control': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'approve', 'delete', 'share', 'manage_access'],
};

/// Ready-made capability sets for the "Custom" level.
const _presets = <String, List<String>>{
  'Read-only, no download': ['view', 'preview'],
  'Read & comment, no download': ['view', 'preview', 'comment'],
  'Reviewer (no download / print)': ['view', 'preview', 'comment', 'approve'],
  'Contributor, no delete': ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version'],
};

typedef GrantResult = ({String principalType, int principalId, String permissionLevel, List<String>? capabilities});

/// An existing grant being edited: who (fixed) and what it allows now.
typedef GrantEdit = ({String principalType, int principalId, String principalName, String permissionLevel, List<String>? capabilities});

/// Grants a new ACL entry: user, group or department + a level, or "Custom" with an
/// exact set of capabilities (e.g. view and preview but no download or
/// print). Returns the choice; the caller calls `grant()`.
///
/// A grant on a document replaces whatever the same person inherits from
/// the folder — so a record can be locked down inside an open folder.
class GrantAccessDialog extends ConsumerStatefulWidget {
  const GrantAccessDialog({super.key, this.targetType = 'document', this.editing, this.fixedUsers, this.roleBlocked = const {}});

  final String targetType;

  /// Set when granting to several people picked beforehand (the access
  /// matrix's selection): no principal picker; the caller grants to each.
  final List<({int id, String name})>? fixedUsers;

  /// user id → capability → role name, for capabilities the person's role
  /// does not allow (role permissions are the ceiling), so the dialog can
  /// warn before granting something that will not take effect.
  final Map<int, Map<String, String>> roleBlocked;

  /// Set to change an existing grant: the principal is fixed, only what it allows changes.
  final GrantEdit? editing;

  @override
  ConsumerState<GrantAccessDialog> createState() => _GrantAccessDialogState();
}

class _GrantAccessDialogState extends ConsumerState<GrantAccessDialog> {
  String _principalType = 'user';
  int? _principalId;
  String _permissionLevel = 'view';
  final Set<String> _custom = {'view', 'preview'};

  @override
  void initState() {
    super.initState();
    final fixed = widget.fixedUsers;
    if (fixed != null && fixed.isNotEmpty) {
      _principalType = 'user';
      _principalId = fixed.first.id;
    }
    final e = widget.editing;
    if (e != null) {
      _principalType = e.principalType;
      _principalId = e.principalId;
      _permissionLevel = e.capabilities != null && e.capabilities!.isNotEmpty ? 'custom' : e.permissionLevel;
      if (e.capabilities != null && e.capabilities!.isNotEmpty) {
        _custom
          ..clear()
          ..addAll(e.capabilities!);
      } else if (e.permissionLevel == 'custom') {
        _permissionLevel = 'custom';
      } else {
        _custom
          ..clear()
          ..addAll(kDefaultLevelCapabilities[e.permissionLevel] ?? const ['view']);
      }
    }
  }

  List<String> _levelCaps(AccessMeta? meta, String level) => meta?.levelCapabilities[level] ?? kDefaultLevelCapabilities[level] ?? const [];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final usersAsync = ref.watch(usersListProvider);
    final groupsAsync = ref.watch(groupsListProvider);
    final departmentsAsync = ref.watch(departmentsListProvider);
    final editing = widget.editing;
    final meta = ref.watch(accessMetaProvider).valueOrNull;
    final capabilities = meta?.capabilities ?? kCapabilityLabels.keys.toList();
    final custom = _permissionLevel == 'custom';
    final effective = custom ? _custom : _levelCaps(meta, _permissionLevel).toSet();

    final fixed = widget.fixedUsers;
    // Who the grant is for (for the role-ceiling warning).
    final forUsers = fixed != null ? fixed.map((u) => u.id).toList() : (_principalType == 'user' && _principalId != null ? [_principalId!] : const <int>[]);
    final names = {for (final u in fixed ?? const <({int id, String name})>[]) u.id: u.name};
    for (final u in usersAsync.valueOrNull ?? const []) {
      names.putIfAbsent(u.id, () => u.fullName);
    }
    final warnings = <String>[
      for (final id in forUsers)
        if ((widget.roleBlocked[id] ?? const {}).keys.where(effective.contains).isNotEmpty)
          '${names[id] ?? 'User #$id'} (${widget.roleBlocked[id]!.values.first}): '
              '${widget.roleBlocked[id]!.keys.where(effective.contains).map((c) => kCapabilityLabels[c]?.$1 ?? c).join(', ')}',
    ];

    return AlertDialog(
      title: Text(
        editing != null
            ? 'Change access for ${editing.principalName}'
            : fixed != null
            ? 'Set access for ${fixed.length} ${fixed.length == 1 ? 'person' : 'people'}'
            : 'Grant access',
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width < 600 ? double.maxFinite : 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (fixed != null) ...[
                Text('FOR', style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final u in fixed.take(12))
                      Chip(avatar: const Icon(Icons.person_outline, size: 16), label: Text(u.name), visualDensity: VisualDensity.compact),
                    if (fixed.length > 12) Chip(label: Text('+${fixed.length - 12} more'), visualDensity: VisualDensity.compact),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Anyone who already has a grant of their own here gets it replaced by this one.', style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                const SizedBox(height: 12),
              ] else if (editing == null) ...[
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'user', label: Text('User'), icon: Icon(Icons.person_outline, size: 16)),
                    ButtonSegment(value: 'group', label: Text('Group'), icon: Icon(Icons.groups_outlined, size: 16)),
                    ButtonSegment(value: 'department', label: Text('Department'), icon: Icon(Icons.apartment_outlined, size: 16)),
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
                          DropdownMenuItem(
                            value: u.id,
                            child: Text('${u.fullName} · ${u.roleName}', overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setState(() => _principalId = v),
                    ),
                  )
                else if (_principalType == 'department')
                  departmentsAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('$e'),
                    data: (departments) => DropdownButtonFormField<int>(
                      initialValue: _principalId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Department', helperText: 'Everyone in the department, including people who join it later'),
                      items: [
                        for (final d in departments)
                          DropdownMenuItem(
                            value: d.id,
                            child: Text(d.name, overflow: TextOverflow.ellipsis),
                          ),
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
                      items: [
                        for (final g in groups)
                          DropdownMenuItem(
                            value: g.id,
                            child: Text(g.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setState(() => _principalId = v),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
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
                  if (custom) ...[
                    TextButton(
                      onPressed: () => setState(
                        () => _custom
                          ..clear()
                          ..addAll(capabilities),
                      ),
                      child: const Text('Select all'),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => _custom
                          ..clear()
                          ..add('view'),
                      ),
                      child: const Text('Clear'),
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (custom)
                    PopupMenuButton<List<String>>(
                      tooltip: 'Presets',
                      onSelected: (caps) => setState(
                        () => _custom
                          ..clear()
                          ..addAll(caps),
                      ),
                      itemBuilder: (_) => [for (final p in _presets.entries) PopupMenuItem(value: p.value, child: Text(p.key))],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_outlined, size: 15, color: tokens.acc),
                          const SizedBox(width: 4),
                          Text(
                            'Presets',
                            style: TextStyle(color: tokens.acc, fontWeight: FontWeight.w600, fontSize: 12.5),
                          ),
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
                            onChanged: !custom || cap == 'view' ? null : (v) => setState(() => v == true ? _custom.add(cap) : _custom.remove(cap)),
                            title: Text(kCapabilityLabels[cap]?.$1 ?? cap, style: const TextStyle(fontSize: 12.5)),
                            subtitle: Text(kCapabilityLabels[cap]?.$2 ?? '', style: TextStyle(fontSize: 10.5, color: tokens.ink3)),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              if (warnings.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: tokens.warn.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_outline, size: 15, color: tokens.warn),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Their role does not allow some of this, so it will not take effect until the role changes (Permissions → Roles):\n'
                          '${warnings.join('\n')}',
                          style: TextStyle(fontSize: 11.5, color: tokens.ink),
                        ),
                      ),
                    ],
                  ),
                ),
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
          child: Text(editing != null ? 'Save' : (fixed != null ? 'Set access' : 'Grant')),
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
