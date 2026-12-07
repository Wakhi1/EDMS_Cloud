import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_providers.dart';
import '../../../../core/auth/deployment_access_provider.dart';
import '../../../../core/license/license_gate_provider.dart';
import '../../../../core/license/license_widgets.dart';
import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/widgets/error_banner.dart';

/// Settings → License: the installed license, its check-in state, and —
/// for the home organisation's System Administrators — Check now, install
/// a new license file (a renewal) or activate by key.
class LicenseSettingsTab extends ConsumerStatefulWidget {
  const LicenseSettingsTab({super.key});

  @override
  ConsumerState<LicenseSettingsTab> createState() => _LicenseSettingsTabState();
}

class _LicenseSettingsTabState extends ConsumerState<LicenseSettingsTab> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(licenseGateControllerProvider.notifier).recheck());
  }

  Future<void> _installFile() async {
    try {
      final content = await pickLicenseFile();
      if (content == null) return;
      await ref.read(licenseGateControllerProvider.notifier).installFile(content);
    } on FormatException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _activateByKey() async {
    final controller = TextEditingController();
    final key = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Activate with a license key'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('The server downloads the signed license for this key from Docsecure and installs it. It needs internet access.', style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 12),
              TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'License key'), onSubmitted: (v) => Navigator.pop(ctx, v.trim())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Activate')),
        ],
      ),
    );
    controller.dispose();
    if (key == null || key.isEmpty) return;
    await ref.read(licenseGateControllerProvider.notifier).activate(key);
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final gate = ref.watch(licenseGateControllerProvider);
    final status = gate.status;
    final canManage = ref.watch(currentUserProvider)?.role == 'System Administrator' && ref.watch(canManageDeploymentProvider);

    ref.listen(licenseGateControllerProvider, (prev, next) {
      if (next.notice != null && next.notice != prev?.notice) _snack(next.notice!);
    });

    if (status == null) {
      return gate.checking ? const Center(child: CircularProgressIndicator()) : const Text('The license status could not be read.');
    }

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LicenseStatusCallout(status),
            const SizedBox(height: 14),
            LicenseDetails(status),
            if (gate.error != null) ...[
              const SizedBox(height: 12),
              ErrorBanner(gate.error!),
            ],
            const SizedBox(height: 16),
            if (canManage)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: gate.submitting ? null : () => ref.read(licenseGateControllerProvider.notifier).checkNow(),
                    icon: gate.submitting
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.sync, size: 16),
                    label: const Text('Check now'),
                  ),
                  OutlinedButton.icon(onPressed: gate.submitting ? null : _installFile, icon: const Icon(Icons.upload_file, size: 16), label: const Text('Install license file…')),
                  TextButton(onPressed: gate.submitting ? null : _activateByKey, child: const Text('Activate with a key…')),
                ],
              )
            else
              Text('Only a System Administrator can renew or re-check the license.', style: TextStyle(fontSize: 12, color: tokens.ink3)),
            const SizedBox(height: 18),
            Text(
              'The server verifies the signed license itself and works offline between check-ins. '
              'It checks in with Docsecure in the background about every ${status.checkInHours ?? 24} hours; if it can\'t, '
              'the EDMS keeps working for ${status.graceDays ?? 7} more days with a reminder, then locks until it reconnects. '
              'Renewals arrive as a new .lic, .json or .txt file — install it here.',
              style: TextStyle(fontSize: 12, color: tokens.ink3, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
