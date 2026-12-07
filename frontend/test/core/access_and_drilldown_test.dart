import 'package:pspf_edms_app/core/access/access.dart';
import 'package:pspf_edms_app/features/repository/providers/repository_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AccessSummary', () {
    final summary = AccessSummary.fromJson({
      'role': 'Records Officer',
      'dataScope': 'own',
      'configScope': 'none',
      'disabledModules': ['clients'],
      'modules': {
        'repository': {'view': true, 'create': true, 'edit': true, 'delete': false, 'export': false, 'configure': false, 'enabled': true},
        'people': {'view': true, 'create': false, 'edit': false, 'delete': false, 'export': false, 'configure': false, 'enabled': true},
        'clients': {'view': true, 'create': true, 'edit': true, 'delete': true, 'export': true, 'configure': true, 'enabled': false},
        'audit': {'view': false, 'enabled': true},
      },
    });

    test('module actions follow the role', () {
      expect(summary.can('repository'), isTrue);
      expect(summary.can('repository', 'edit'), isTrue);
      expect(summary.can('repository', 'export'), isFalse);
      expect(summary.can('audit'), isFalse);
    });

    test('a turned-off module is off even when the role allows it', () {
      expect(summary.isEnabled('clients'), isFalse);
      expect(summary.can('clients'), isFalse);
      expect(summary.can('clients', 'create'), isFalse);
    });

    test('users and departments map onto the people module', () {
      expect(summary.can('users'), isTrue);
      expect(summary.can('departments', 'edit'), isFalse);
    });

    test('modules outside the matrix are left to the server', () {
      expect(summary.can('sharing'), isTrue);
    });

    test('permissive default before /my-access answers', () {
      expect(AccessSummary.permissive.can('audit', 'delete'), isTrue);
    });
  });

  group('RepositoryFilters.fromQuery', () {
    test('retention worklist from the dashboard', () {
      final f = RepositoryFilters.fromQuery({'retention': 'none'});
      expect(f.retention, 'none');
      expect(f.hasDrillDown, isTrue);
      expect(f.status, isNull);
    });

    test('entity filters with a label', () {
      final f = RepositoryFilters.fromQuery({'clientId': '7', 'label': 'Client: Acme'});
      expect(f.clientId, 7);
      expect(f.entityLabel, 'Client: Acme');
      expect(f.withoutDrillDown().hasDrillDown, isFalse);
    });

    test('unknown retention values and bad ids are ignored', () {
      final f = RepositoryFilters.fromQuery({'retention': 'drop table', 'ownerId': 'x', 'status': 'draft'});
      expect(f.retention, isNull);
      expect(f.ownerId, isNull);
      expect(f.status, 'draft');
      expect(f.hasDrillDown, isFalse);
    });

    test('copyWith keeps the drill-down', () {
      final f = RepositoryFilters.fromQuery({'departmentId': '3'}).copyWith(q: 'loan');
      expect(f.departmentId, 3);
      expect(f.q, 'loan');
    });
  });
}
