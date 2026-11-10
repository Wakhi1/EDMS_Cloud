import 'package:flutter/material.dart';

import '../../../core/models/folder_row.dart';
import '../../../core/theme/pspf_tokens.dart';

/// Picks the Repository folder automated intake (a capture connector or a
/// local agent key) files documents into, and says where that folder's
/// files are physically stored — the folder's own storage location, or the
/// active "new uploads" location when it has none.
///
/// [emptyLabel] names what happens with no folder chosen: null makes the
/// choice required (a warning shows until one is picked).
class DestinationFolderField extends StatelessWidget {
  const DestinationFolderField({
    super.key,
    required this.folders,
    required this.value,
    required this.onChanged,
    this.label = 'Destination folder in the Repository',
    this.emptyLabel,
  });

  final List<FolderRow> folders;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final sorted = [...folders]..sort((a, b) => a.path.compareTo(b.path));
    final selected = sorted.where((f) => f.id == value).firstOrNull;

    final String helper;
    Color? helperColor;
    if (selected != null) {
      helper = selected.storageProviderName != null
          ? 'Filed into "${selected.path}", stored in ${selected.storageProviderName}${selected.storagePrefix != null ? ' / ${selected.storagePrefix}' : ''}'
          : 'Filed into "${selected.path}", stored in the storage location set for new uploads';
    } else if (emptyLabel != null) {
      helper = emptyLabel!;
    } else {
      helper = 'Required — nothing is captured until a destination is chosen';
      helperColor = tokens.warn;
    }

    return DropdownButtonFormField<int?>(
      // Keyed on the value so an outside change (e.g. after save) re-seeds it.
      key: ValueKey(selected?.id),
      initialValue: selected?.id,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        helperStyle: helperColor == null ? null : TextStyle(color: helperColor, fontWeight: FontWeight.w600),
      ),
      items: [
        if (emptyLabel != null) const DropdownMenuItem<int?>(value: null, child: Text('— Use the default —')),
        for (final f in sorted)
          DropdownMenuItem<int?>(
            value: f.id,
            child: Text(f.path, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
