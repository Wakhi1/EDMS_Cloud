import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/utils/format_bytes.dart';

final folderPropertiesProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>(
  (ref, id) => ref.watch(foldersApiProvider).properties(id),
);

/// Folder → Properties: where it is, who made it, what it holds (this
/// folder and everything under it), its defaults and its access summary.
class FolderPropertiesDialog extends ConsumerWidget {
  const FolderPropertiesDialog({super.key, required this.folderId});

  final int folderId;

  static Future<void> show(BuildContext context, int folderId) =>
      showDialog<void>(context: context, builder: (_) => FolderPropertiesDialog(folderId: folderId));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final async = ref.watch(folderPropertiesProvider(folderId));
    return AlertDialog(
      title: Row(children: [
        Icon(PhosphorIconsDuotone.folder, color: tokens.accD),
        const SizedBox(width: 8),
        Expanded(child: Text(async.value?['name'] as String? ?? 'Folder properties', overflow: TextOverflow.ellipsis)),
      ]),
      content: SizedBox(
        width: 520,
        child: async.when(
          loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad)),
          data: (p) => _Body(p: p),
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(PhosphorIconsRegular.lockKey, size: 16),
          label: const Text('Manage access'),
          onPressed: () {
            Navigator.of(context).pop();
            context.go('/permissions/folder/$folderId');
          },
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.p});

  final Map<String, dynamic> p;

  static String _date(Object? v) {
    if (v == null) return '—';
    final d = DateTime.tryParse('$v');
    return d == null ? '$v' : DateFormat('d MMM yyyy, HH:mm').format(d.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final contents = (p['contents'] as Map?)?.cast<String, dynamic>() ?? const {};
    final direct = (contents['direct'] as Map?)?.cast<String, dynamic>() ?? const {};
    final total = (contents['total'] as Map?)?.cast<String, dynamic>() ?? const {};
    final access = (p['access'] as Map?)?.cast<String, dynamic>() ?? const {};
    final caps = ((access['my_capabilities'] as List?) ?? const []).map((e) => '$e').toList();

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(title.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: .6, fontWeight: FontWeight.w700, color: tokens.ink3)),
    );
    Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 150, child: Text(k, style: TextStyle(color: tokens.ink2, fontSize: 13))),
        Expanded(child: SelectableText(v, style: TextStyle(color: tokens.ink, fontSize: 13))),
      ]),
    );
    String n(Map<String, dynamic> m, String k) => NumberFormat.decimalPattern().format((m[k] as num?) ?? 0);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          section('General'),
          kv('Location', '${p['path'] ?? '—'}'),
          kv('Parent', '${p['parent_path'] ?? '(top level)'}'),
          kv('Created', _date(p['created_at'])),
          kv('Created by', '${p['created_by_name'] ?? '—'}'),
          kv('Department', '${p['department_name'] ?? '—'}'),
          kv('Retention class', '${p['retention_class_name'] ?? '—'}'),
          kv('Storage location', [p['storage_provider_name'] ?? 'Default', if ((p['storage_prefix'] ?? '').toString().isNotEmpty) '/${p['storage_prefix']}'].join(' ')),
          section('Contents'),
          Table(
            columnWidths: const {0: FixedColumnWidth(150)},
            children: [
              TableRow(children: [
                const SizedBox(),
                Text('This folder', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: tokens.ink2)),
                Text('Including subfolders', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: tokens.ink2)),
              ]),
              for (final (label, fmt) in <(String, String Function(Map<String, dynamic>))>[
                ('Subfolders', (m) => identical(m, direct) ? '${p['direct_subfolders'] ?? 0}' : '${p['subfolders'] ?? 0}'),
                ('Records', (m) => n(m, 'documents')),
                ('Size', (m) => formatBytes(((m['size_bytes'] as num?) ?? 0).toInt())),
                ('Pages', (m) => n(m, 'pages')),
                ('Archived', (m) => n(m, 'archived')),
                ('Scans without text', (m) => n(m, 'without_text')),
                ('Last change', (m) => _date(m['last_modified'])),
              ])
                TableRow(children: [
                  Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(label, style: TextStyle(color: tokens.ink2, fontSize: 13))),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(fmt(direct), style: const TextStyle(fontSize: 13))),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(fmt(total), style: const TextStyle(fontSize: 13))),
                ]),
            ],
          ),
          section('Access'),
          kv('Restricted', access['restricted'] == true
              ? 'Yes: ${access['own_grants'] ?? 0} grant(s) here, ${access['inherited_grants'] ?? 0} inherited'
              : 'No: anyone whose role allows Repository access'),
          kv('Your permissions', caps.isEmpty ? '—' : caps.join(', ')),
        ],
      ),
    );
  }
}
