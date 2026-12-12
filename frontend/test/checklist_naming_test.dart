import 'package:flutter_test/flutter_test.dart';
import 'package:pspf_edms_app/features/clients/checklists/checklist_naming.dart';

/// Mirrors backend/test/checklistFileName.test.js — the app's preview and
/// the server's stored name must agree.
void main() {
  String build(String pattern, {String clientName = 'Beketela Investment', String? clientCode = '2232', String documentType = 'Form J', bool sanitize = true}) =>
      buildChecklistBaseName(pattern, clientName: clientName, clientCode: clientCode, documentType: documentType, checklistType: 'Company', itemNo: 3, date: DateTime(2026, 12, 12), sanitize: sanitize);

  const pattern = '{client_name}_{client_code}_{document_type}';

  test('default pattern', () {
    expect(build(pattern), 'Beketela Investment_2232_Form J');
  });

  test('every token', () {
    expect(build('{item_no}-{checklist_type}_{client_code}_{document_type}_{date}'), '03-Company_2232_Form J_20261212');
  });

  test('an empty client code leaves no doubled separator', () {
    expect(build(pattern, clientCode: ''), 'Beketela Investment_Form J');
    expect(build('{client_code}_{document_type}', clientCode: null), 'Form J');
  });

  test('sanitizing', () {
    expect(build(pattern, documentType: 'Resolution: "Open" Account?'), 'Beketela Investment_2232_Resolution-Open- Account');
    expect(build(pattern, documentType: 'Resolution: "Open" Account?', sanitize: false), 'Beketela Investment_2232_Resolution: "Open" Account?');
    expect(build(pattern, documentType: r'ID/Passport\Copy', sanitize: false), 'Beketela Investment_2232_ID-Passport-Copy');
  });

  test('final file name keeps the real extension', () {
    expect(finalChecklistFileName('My name', '.pdf'), 'My name.pdf');
    expect(finalChecklistFileName('My name.pdf', '.pdf'), 'My name.pdf');
    expect(finalChecklistFileName('Name. . ', '.png'), 'Name.png');
    expect(fileExtension('Scan.PDF'), '.pdf');
  });

  test('pattern validation', () {
    expect(validateNamingPattern(pattern), isNull);
    expect(validateNamingPattern('plain'), isNotNull);
    expect(validateNamingPattern('{client_name}_{nope}'), contains('Unknown'));
  });
}
