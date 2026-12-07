import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/branding/branding_provider.dart';
import '../../../core/license/license_gate_provider.dart';
import '../../../core/license/license_widgets.dart';
import '../../../core/models/company_branding.dart';
import '../../../core/theme/pspf_tokens.dart';
import '../../../core/widgets/company_logo_box.dart';
import '../../../core/widgets/error_banner.dart';

/// Shown instead of the login screen whenever this deployment doesn't
/// currently hold an active license — go_router's redirect (see
/// core/router/app_router.dart) forces every route here until
/// [LicenseGateState.active] is true, then forwards straight to /login on
/// its own (this screen never navigates itself). Mirrors LoginScreen's
/// split hero/form layout so the two feel like one continuous flow.
class LicenseActivationScreen extends ConsumerStatefulWidget {
  const LicenseActivationScreen({super.key});

  @override
  ConsumerState<LicenseActivationScreen> createState() => _LicenseActivationScreenState();
}

class _LicenseActivationScreenState extends ConsumerState<LicenseActivationScreen> {
  final _keyController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _useKey = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _submitKey() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(licenseGateControllerProvider.notifier).activate(_keyController.text.trim());
  }

  Future<void> _installFile() async {
    try {
      final content = await pickLicenseFile();
      if (content == null) return;
      await ref.read(licenseGateControllerProvider.notifier).installFile(content);
    } on FormatException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final gateState = ref.watch(licenseGateControllerProvider);
    final status = gateState.status;
    final locked = status != null && status.hasLicense && !status.active;
    final busy = gateState.submitting;

    // Shown for a locked license — why, and what to do.
    final intro = locked
        ? 'Reconnect this server to the internet and choose Check again, or install a renewed license file from Docsecure.'
        : 'Install the license file Docsecure sent your organization (.lic, .json or .txt), or enter its license key.';

    return Scaffold(
      backgroundColor: tokens.paper,
      body: Row(
        children: [
          if (wide) Expanded(flex: 5, child: _HeroPanel(tokens: tokens)),
          Expanded(
            flex: 4,
            child: Container(
              color: tokens.paper,
              padding: EdgeInsets.symmetric(horizontal: wide ? 34 : 20, vertical: wide ? 42 : 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(licenseStatusTitle(status?.status), style: textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(intro, style: textTheme.bodyMedium?.copyWith(color: tokens.ink2)),
                          const SizedBox(height: 16),
                          if (locked) ...[
                            LicenseStatusCallout(status),
                            const SizedBox(height: 10),
                            LicenseDetails(status, compact: true),
                            const SizedBox(height: 14),
                          ],
                          if (gateState.error != null && gateState.error != status?.message) ...[
                            ErrorBanner(gateState.error!),
                            const SizedBox(height: 14),
                          ],
                          if (locked) ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: busy ? null : () => ref.read(licenseGateControllerProvider.notifier).checkNow(),
                                icon: busy ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.sync, size: 18),
                                label: const Text('CHECK AGAIN'),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: (locked ? OutlinedButton.icon : ElevatedButton.icon)(
                              onPressed: busy ? null : _installFile,
                              icon: busy && !locked ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.upload_file, size: 18),
                              label: const Text('INSTALL LICENSE FILE'),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text('Accepts .lic, .json and .txt license files. The signature is verified on this server.', style: textTheme.bodySmall?.copyWith(color: tokens.ink3)),
                          const SizedBox(height: 18),
                          if (!_useKey)
                            TextButton(onPressed: busy ? null : () => setState(() => _useKey = true), child: const Text('Have a license key instead?'))
                          else ...[
                            Text('LICENSE KEY', style: textTheme.labelMedium),
                            const SizedBox(height: 4),
                            TextFormField(
                              controller: _keyController,
                              enabled: !busy,
                              autofocus: true,
                              decoration: const InputDecoration(hintText: 'e.g. 8204d187-9133-4bff-bda1-268f77b1d88c'),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your license key.' : null,
                              onFieldSubmitted: (_) => _submitKey(),
                            ),
                            const SizedBox(height: 6),
                            Text('The server downloads the signed license for this key — it needs internet access.', style: textTheme.bodySmall?.copyWith(color: tokens.ink3)),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(onPressed: busy ? null : _submitKey, child: const Text('ACTIVATE WITH KEY')),
                            ),
                          ],
                          if (!locked) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: TextButton(
                                onPressed: busy ? null : () => ref.read(licenseGateControllerProvider.notifier).recheck(),
                                child: const Text('Already activated? Check again'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPanel extends ConsumerWidget {
  const _HeroPanel({required this.tokens});

  final PspfTokens tokens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final branding = ref.watch(companyBrandingProvider).valueOrNull ?? CompanyBranding.fallback;
    return Container(
      color: tokens.surf2,
      padding: const EdgeInsets.fromLTRB(46, 42, 46, 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CompanyLogoBox(),
          const SizedBox(height: 22),
          Text('KINGDOM OF ESWATINI', style: textTheme.labelMedium?.copyWith(letterSpacing: 0.22, color: tokens.ink3)),
          const SizedBox(height: 8),
          SizedBox(width: 320, child: Text(branding.name, style: textTheme.displaySmall)),
          const SizedBox(height: 18),
          SizedBox(
            width: 380,
            child: Text(
              'Electronic Document & Records Management System, licensed and supported by Docsecure Eswatini.',
              style: textTheme.bodyLarge?.copyWith(color: tokens.ink2),
            ),
          ),
          const Spacer(),
          Text(
            'The license is verified on this server and checked in with Docsecure from time to time. The EDMS keeps working offline between check-ins.',
            style: textTheme.bodySmall?.copyWith(color: tokens.ink3),
          ),
        ],
      ),
    );
  }
}
