import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/license_status.dart';
import '../theme/pspf_tokens.dart';
import '../theme/ui_config.dart';
import 'license_gate_provider.dart';

/// Lets the user choose a .lic / .json / .txt license file and returns its
/// text, or null if cancelled. Throws [FormatException] for unreadable files.
Future<String?> pickLicenseFile() async {
  final file = await FilePicker.pickFile(
    dialogTitle: 'Choose the license file from Docsecure',
    type: FileType.custom,
    allowedExtensions: const ['lic', 'json', 'txt'],
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > 64 * 1024) throw const FormatException('That file is too large to be a license.');
  return utf8.decode(bytes, allowMalformed: true);
}

/// Readable heading for each license status.
String licenseStatusTitle(String? status) => switch (status) {
      'active' => 'License active',
      'grace' => 'Working offline — grace period',
      'lapsed' => 'License needs to be confirmed online',
      'clock_rollback' => 'Server clock went back',
      'revoked' => 'License no longer valid',
      'expired' => 'License expired',
      'tampered' => 'Stored license could not be verified',
      'not_configured' => 'Licensing is not configured',
      _ => 'Activate this deployment',
    };

String _fmt(String? iso) {
  if (iso == null) return '—';
  final t = DateTime.tryParse(iso)?.toLocal();
  return t == null ? iso : DateFormat('d MMM yyyy, HH:mm').format(t);
}

/// Key/value details of the installed license (Settings → License, activation screen).
class LicenseDetails extends StatelessWidget {
  const LicenseDetails(this.status, {super.key, this.compact = false});

  final LicenseStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final s = status;
    String hours(num? h) => h == null ? '—' : (h % 24 == 0 && h >= 24 ? '${h ~/ 24} day${h == 24 ? '' : 's'}' : '$h hours');
    final rows = <(String, String)>[
      ('Organization', s.companyName ?? s.companyCode ?? '—'),
      if (!compact) ('License type', s.licenseType ?? '—'),
      if (!compact) ('License key', s.licenseKey ?? '—'),
      ('Expires', s.expiresAt == null ? '—' : '${_fmt(s.expiresAt)}${s.countdown != null ? '  ·  ${s.countdown}' : ''}'),
      if (!compact && s.maxUsers != null) ('Users allowed', '${s.maxUsers}'),
      ('Check in every', hours(s.checkInHours)),
      ('Offline grace', s.graceDays == null ? '—' : '${s.graceDays} day${s.graceDays == 1 ? '' : 's'}'),
      ('Last confirmed online', s.lastOnlineCheckAt == null ? 'Not yet' : _fmt(s.lastOnlineCheckAt)),
      if (s.checkDueAt != null) ('Next check-in due', _fmt(s.checkDueAt)),
      if (s.inGrace && s.graceEndsAt != null) ('Locks if still offline', _fmt(s.graceEndsAt)),
      if (s.lastCheckError != null) ('Last check-in problem', s.lastCheckError!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 160, child: Text(k, style: TextStyle(fontSize: 12.5, color: tokens.ink3))),
                Expanded(child: SelectableText(v, style: TextStyle(fontSize: 12.5, color: tokens.ink))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Colour-coded status line: green active, amber grace, red locked.
class LicenseStatusCallout extends StatelessWidget {
  const LicenseStatusCallout(this.status, {super.key});

  final LicenseStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final s = status;
    final color = s.status == 'active' && s.warning == null
        ? tokens.ok
        : (s.active ? tokens.warn : tokens.bad);
    final icon = s.status == 'active' && s.warning == null
        ? Icons.verified_outlined
        : (s.active ? Icons.schedule : Icons.lock_outline);
    final text = s.warning ?? s.message ?? '';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Color.lerp(tokens.paper, color, 0.10),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(licenseStatusTitle(s.status), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tokens.ink)),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(text, style: TextStyle(fontSize: 12.5, color: tokens.ink2, height: 1.35)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin banner across every page while the license is in its grace period
/// or close to expiry. Hidden otherwise.
class LicenseWarningBanner extends ConsumerWidget {
  const LicenseWarningBanner({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(licenseGateControllerProvider);
    final s = gate.status;
    final tokens = context.tokens;
    final ui = context.ui;
    final show = s != null && s.active && s.warning != null;
    final Widget content = !show
        ? const SizedBox(width: double.infinity)
        : Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: ui.pagePadding.left, vertical: 8),
            decoration: BoxDecoration(
              color: Color.lerp(tokens.paper, tokens.warn, 0.16),
              border: Border(left: BorderSide(color: tokens.warn, width: 3), bottom: BorderSide(color: tokens.line)),
            ),
            child: Row(
              children: [
                Icon(s.inGrace ? Icons.wifi_off_outlined : Icons.event_outlined, size: 18, color: tokens.ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: s.inGrace ? 'License offline.  ' : 'License expiring.  ', style: TextStyle(fontWeight: FontWeight.w600, color: tokens.ink)),
                      TextSpan(text: s.warning, style: TextStyle(color: tokens.ink2)),
                    ]),
                    style: const TextStyle(fontSize: 13, height: 1.3),
                  ),
                ),
                const SizedBox(width: 12),
                if (s.inGrace)
                  gate.submitting
                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: tokens.ink2))
                      : TextButton(onPressed: () => ref.read(licenseGateControllerProvider.notifier).checkNow(), child: const Text('Check now')),
                if (onOpenSettings != null) TextButton(onPressed: onOpenSettings, child: const Text('License details')),
              ],
            ),
          );
    return AnimatedSize(
      duration: ui.b('animations') ? const Duration(milliseconds: 160) : Duration.zero,
      alignment: Alignment.topCenter,
      child: content,
    );
  }
}
