import 'dart:io';

import 'package:path_provider/path_provider.dart';

const supported = true;

/// Resolve on the UI isolate (path_provider uses platform channels, which
/// worker isolates don't have); every other function takes the result, so
/// they can run on workers.
Future<String?> resolveRoot() async {
  final base = await getApplicationSupportDirectory();
  return '${base.path}${Platform.pathSeparator}offline_cache';
}

String _join(List<String> parts) => parts.join(Platform.pathSeparator);

Future<String?> readLastScope(String root) async {
  final f = File(_join([root, 'last_scope']));
  if (!await f.exists()) return null;
  final s = (await f.readAsString()).trim();
  return s.isEmpty ? null : s;
}

Future<void> writeLastScope(String root, String? scope) async {
  final f = File(_join([root, 'last_scope']));
  await f.parent.create(recursive: true);
  await f.writeAsString(scope ?? '', flush: true);
}

Future<void> writeEntry(String root, String scope, String file, String text) async {
  final dir = Directory(_join([root, scope]));
  await dir.create(recursive: true);
  final target = File(_join([dir.path, file]));
  final tmp = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
  await tmp.writeAsString(text, flush: true);
  await tmp.rename(target.path);
}

Future<String?> readEntry(String root, String scope, String file) async {
  final f = File(_join([root, scope, file]));
  if (!await f.exists()) return null;
  return f.readAsString();
}

Future<void> deleteScope(String root, String scope) async {
  final dir = Directory(_join([root, scope]));
  if (await dir.exists()) await dir.delete(recursive: true);
}
