import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/access/access.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/auth/auth_providers.dart';
import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/theme/ui_config.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/stat_grid.dart';

/// Settings → Feature flags: switch whole modules off for this organisation
/// without touching anything else. A module that is off disappears from
/// every menu and its API answers "turned off" — for everyone, System
/// Administrators included. No data is removed; switching it back on
/// restores it as it was. Core modules (Repository, viewer, access,
/// people, settings) can't be turned off.
class FeatureFlagsTab extends ConsumerStatefulWidget {
  const FeatureFlagsTab({super.key});

  @override
  ConsumerState<FeatureFlagsTab> createState() => _FeatureFlagsTabState();
}

class _FeatureFlagsTabState extends ConsumerState<FeatureFlagsTab> {
  final _busy = <String>{};

  static const _effects = <String, String>{
    'approvals': 'Approval inbox and decisions. Workflows can still be designed but nothing is routed for approval.',
    'workflow': 'Workflow designer, automatic routing of new uploads and "Route for approval". Uploading is not affected.',
    'capture': 'Capture & Scan batches and OCR intake. Smart Upload keeps working for anyone who may create records in the Repository.',
    'indexing': 'Managing record-number pools. Uploads keep working: record numbers are then issued automatically, in sequence.',
    'retention': 'Retention classes, disposal schedules and the disposal queue.',
    'audit': 'The audit trail screen (events are still recorded).',
    'reports': 'Reports and report templates.',
    'clients': 'Clients (CRM) and linking records to clients. Existing links are kept.',
    'comments': 'Discussion threads on records (approval decisions are still recorded).',
    'sharing': 'Public share links. Existing links stop working while this is off.',
    'integrations': 'Email/SMS/storage integrations screen.',
  };

  Future<void> _toggle(FeatureFlag f, bool enabled) async {
    if (!enabled) {
      final ok = await ConfirmDialog.show(
        context,
        title: 'Turn off ${f.label}?',
        body: _effects[f.key] ?? 'The module is hidden and its features are unavailable.',
        note: 'Applies to everyone in this organisation immediately. Nothing is deleted — turn it back on at any time.',
        okLabel: 'Turn off',
        danger: true,
      );
      if (ok == null) return;
    }
    setState(() => _busy.add(f.key));
    try {
      await ref.read(accessApiProvider).setFeature(f.key, enabled);
      ref.invalidate(featureFlagsProvider);
      ref.invalidate(myAccessProvider);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy.remove(f.key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isAdmin = ref.watch(currentUserProvider)?.role == 'System Administrator';
    final flagsAsync = ref.watch(featureFlagsProvider);
    return flagsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e is ApiException ? e.message : '$e', style: TextStyle(color: tokens.bad))),
      data: (flags) {
        final toggleable = flags.where((f) => f.toggleable).toList();
        final core = flags.where((f) => !f.toggleable).toList();
        final off = toggleable.where((f) => !f.enabled).length;
        return ListView(
          children: [
            StatGrid(
              items: [
                StatItem(Icons.apps_outlined, 'Modules', '${flags.length}'),
                StatItem(Icons.toggle_on_outlined, 'Switchable', '${toggleable.length}'),
                StatItem(Icons.check_circle_outline, 'On', '${toggleable.length - off}', color: tokens.ok),
                StatItem(Icons.toggle_off_outlined, 'Off', '$off', color: off > 0 ? tokens.warn : null),
                StatItem(Icons.lock_outline, 'Always on (core)', '${core.length}'),
              ],
            ),
            const SizedBox(height: 14),
            if (!isAdmin)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('Only a System Administrator can change feature flags.', style: TextStyle(color: tokens.ink2, fontSize: 12)),
              ),
            Text('SWITCHABLE MODULES', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Container(
              clipBehavior: context.ui.cardClip,
              decoration: BoxDecoration(borderRadius: context.ui.cardRadius, color: tokens.surf, border: context.ui.cardBorder(tokens.line)),
              child: Column(
                children: [
                  for (var i = 0; i < toggleable.length; i++)
                    Container(
                      decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: tokens.line))),
                      child: SwitchListTile(
                        value: toggleable[i].enabled,
                        onChanged: !isAdmin || _busy.contains(toggleable[i].key) ? null : (v) => _toggle(toggleable[i], v),
                        title: Row(
                          children: [
                            Text(toggleable[i].label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(width: 8),
                            TagChip(toggleable[i].group),
                            if (!toggleable[i].enabled) ...[const SizedBox(width: 6), TagChip('Off', color: tokens.warn)],
                          ],
                        ),
                        subtitle: Text(_effects[toggleable[i].key] ?? '', style: TextStyle(fontSize: 11.5, color: tokens.ink2)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('CORE — ALWAYS ON', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final f in core) TagChip(f.label, icon: Icons.lock_outline, color: tokens.accD)],
            ),
          ],
        );
      },
    );
  }
}
