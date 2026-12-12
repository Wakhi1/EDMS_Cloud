/// Standard file names for checklist uploads — the app-side mirror of
/// backend/utils/checklistFileName.js, used for live previews. The server
/// applies the same rules again when it stores the file, so the preview
/// and the stored name agree.
library;

const checklistNamingTokens = <String, String>{
  'client_name': 'Client name',
  'client_code': 'Client code',
  'document_type': 'Document label',
  'checklist_type': 'Checklist type',
  'item_no': 'Item number (01, 02…)',
  'date': 'Upload date (YYYYMMDD)',
};

/// Accepted upload extensions (without the dot).
const checklistUploadExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'docx'];

final _alwaysUnsafe = RegExp(r'[/\\\x00-\x1f\x7f]');
final _illegal = RegExp(r'[:*?"<>|]');
const _maxBaseLength = 180;

String _yyyymmdd(DateTime d) => '${d.year}${'${d.month}'.padLeft(2, '0')}${'${d.day}'.padLeft(2, '0')}';

/// Strips path separators and control characters always; the characters
/// Windows/macOS refuse (: * ? " < > |) too when [sanitize] is on.
String cleanFileName(String name, {bool sanitize = true}) {
  var out = name.replaceAll(_alwaysUnsafe, '-');
  if (sanitize) out = out.replaceAll(_illegal, '-');
  out = out.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll(RegExp(r'[. ]+$'), '');
  if (out.length > _maxBaseLength) out = out.substring(0, _maxBaseLength).trim();
  return out;
}

String _tidy(String name) => name.replaceAllMapped(RegExp(r'([_\-.])(?:\s*\1)+'), (m) => m.group(1)!).replaceAll(RegExp(r'^[\s_\-.]+|[\s_\-]+$'), '');

/// The file name (without extension) [pattern] gives.
String buildChecklistBaseName(
  String pattern, {
  required String clientName,
  String? clientCode,
  required String documentType,
  String? checklistType,
  int? itemNo,
  DateTime? date,
  bool sanitize = true,
}) {
  final values = {
    'client_name': clientName,
    'client_code': clientCode ?? '',
    'document_type': documentType,
    'checklist_type': checklistType ?? '',
    'item_no': itemNo == null ? '' : '$itemNo'.padLeft(2, '0'),
    'date': _yyyymmdd(date ?? DateTime.now()),
  };
  final filled = pattern.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => values.containsKey(m.group(1)) ? values[m.group(1)]!.trim() : m.group(0)!);
  final out = _tidy(cleanFileName(_tidy(filled), sanitize: sanitize));
  return out.isEmpty ? 'document' : out;
}

/// ".pdf" from "Scan.PDF", "" when there is none.
String fileExtension(String fileName) {
  final m = RegExp(r'\.([A-Za-z0-9]{1,8})$').firstMatch(fileName);
  return m == null ? '' : '.${m.group(1)!.toLowerCase()}';
}

/// A typed name made safe, always ending in [ext].
String finalChecklistFileName(String requested, String ext, {bool sanitize = true}) {
  var base = requested.trim();
  if (ext.isNotEmpty && base.toLowerCase().endsWith(ext)) base = base.substring(0, base.length - ext.length);
  base = cleanFileName(base, sanitize: sanitize);
  return '${base.isEmpty ? 'document' : base}$ext';
}

/// Null when [pattern] is usable, else what is wrong with it.
String? validateNamingPattern(String pattern) {
  final p = pattern.trim();
  if (p.isEmpty) return 'The naming pattern is empty';
  final used = RegExp(r'\{(\w+)\}').allMatches(p).map((m) => m.group(1)!).toList();
  if (used.isEmpty) return 'Use at least one token, e.g. {client_name}';
  final unknown = used.where((t) => !checklistNamingTokens.containsKey(t)).toList();
  if (unknown.isNotEmpty) return 'Unknown: ${unknown.map((t) => '{$t}').join(', ')}';
  return null;
}
