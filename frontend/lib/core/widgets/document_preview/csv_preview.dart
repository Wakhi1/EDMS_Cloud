import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';

import '../../perf/worker_pool.dart';
import '../../theme/pspf_tokens.dart';
import '../controlled_scrollbar.dart';

/// CSV preview — parsed with proper RFC4180 quoting/escaping (not a naive
/// String.split(',')) and rendered as a scrollable table. Parsing runs once,
/// on a worker core (big exports can be tens of MB), and the table shows the
/// first [maxRows] rows — a DataTable with every row of a huge file would
/// freeze the UI.
class CsvPreview extends StatefulWidget {
  const CsvPreview({super.key, required this.bytes, this.maxRows = 1000});

  final Uint8List bytes;
  final int maxRows;

  @override
  State<CsvPreview> createState() => _CsvPreviewState();
}

class _CsvPreviewState extends State<CsvPreview> {
  late Future<List<List<dynamic>>> _rows = _parse();

  Future<List<List<dynamic>>> _parse() {
    final bytes = widget.bytes;
    return WorkerPool.instance.runIfHeavy(() => csv.decode(utf8.decode(bytes)), cost: bytes.length, threshold: 64 * 1024);
  }

  @override
  void didUpdateWidget(CsvPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.bytes, widget.bytes)) _rows = _parse();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return FutureBuilder<List<List<dynamic>>>(
      future: _rows,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Couldn\'t parse this CSV file: ${snapshot.error}', style: TextStyle(color: tokens.bad), textAlign: TextAlign.center),
            ),
          );
        }
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) {
          return Center(child: Text('This CSV file is empty.', style: TextStyle(color: tokens.ink2)));
        }

        final header = rows.first;
        final total = rows.length - 1;
        final body = rows.skip(1).take(widget.maxRows).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (total > body.length)
              Container(
                color: tokens.surf2,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text('Showing the first ${body.length} of $total rows. Download the file to see all of it.', style: TextStyle(fontSize: 12, color: tokens.ink2)),
              ),
            Expanded(
              child: ControlledScrollbar(
                builder: (controller) => SingleChildScrollView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(tokens.surf2),
                      columns: [for (final cell in header) DataColumn(label: Text('$cell', style: const TextStyle(fontWeight: FontWeight.w600)))],
                      rows: [
                        for (final row in body)
                          DataRow(cells: [for (var i = 0; i < header.length; i++) DataCell(Text(i < row.length ? '${row[i]}' : ''))]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
