// Web: memory-only cache (no file system).
const supported = false;

Future<String?> resolveRoot() async => null;
Future<String?> readLastScope(String root) async => null;
Future<void> writeLastScope(String root, String? scope) async {}
Future<void> writeEntry(String root, String scope, String file, String text) async {}
Future<String?> readEntry(String root, String scope, String file) async => null;
Future<void> deleteScope(String root, String scope) async {}
