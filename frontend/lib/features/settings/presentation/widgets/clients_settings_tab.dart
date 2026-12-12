import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/access/access.dart';
import '../../../../core/theme/pspf_tokens.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../clients/checklists/checklist_types_screen.dart';
import '../../../clients/client_profile.dart';

/// Settings → Clients: client types (and the checklists each starts with),
/// identifiers used for fraud checks, and KYC checklist types.
class ClientsSettingsTab extends ConsumerWidget {
  const ClientsSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final access = ref.watch(accessProvider);
    if (!access.can('clients', 'view')) {
      return const EmptyState(message: 'The Clients module is off or not available to your role.');
    }
    if (!access.can('clients', 'configure')) {
      return const EmptyState(message: 'Changing client configuration needs the Clients "configure" permission.');
    }
    return DefaultTabController(
      length: 3,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: tokens.accD,
          tabs: const [
            Tab(icon: Icon(Icons.category_outlined, size: 18), text: 'Client types'),
            Tab(icon: Icon(Icons.checklist_rtl, size: 18), text: 'Checklist types'),
            Tab(icon: Icon(Icons.fingerprint, size: 18), text: 'Identifiers'),
          ],
        ),
        const SizedBox(height: 10),
        const Expanded(
          child: TabBarView(children: [
            ClientTypesScreen(embedded: true),
            ChecklistTypesScreen(embedded: true),
            ClientTypesScreen(embedded: true, initialTab: 1),
          ]),
        ),
      ]),
    );
  }
}
