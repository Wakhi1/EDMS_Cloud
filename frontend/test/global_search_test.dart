import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pspf_edms_app/core/api/api_client.dart';
import 'package:pspf_edms_app/core/api/api_providers.dart';
import 'package:pspf_edms_app/core/api/resources/search_api.dart';
import 'package:pspf_edms_app/core/auth/auth_providers.dart';
import 'package:pspf_edms_app/core/theme/pspf_tokens.dart';
import 'package:pspf_edms_app/features/search/presentation/global_search.dart';

class _FakeSearchApi extends SearchApi {
  _FakeSearchApi() : super(ApiClient());

  final queries = <String>[];

  @override
  Future<QuickResults> quick(String q) async {
    queries.add(q);
    return (
      q: q,
      records: [
        (id: 7, recordNo: 'PV-2026-7673', title: 'Payment voucher March', status: 'draft', documentType: 'Payment Voucher', folderPath: 'Finance', matchedOn: 'title'),
        (id: 8, recordNo: 'PV-2026-0334', title: 'Payment voucher April', status: 'approved', documentType: 'Payment Voucher', folderPath: 'Finance', matchedOn: 'title'),
      ],
      folders: [(id: 3, name: 'Payments', path: 'Finance / Payments', documents: 4)],
    );
  }
}

/// A parent that rebuilds on demand — the app bar rebuilds like this whenever
/// notifications or the theme change.
final _rebuildTick = StateProvider<int>((ref) => 0);

Future<(GoRouter, _FakeSearchApi)> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = _FakeSearchApi();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          appBar: AppBar(
            title: Consumer(
              builder: (context, ref, _) {
                ref.watch(_rebuildTick);
                return const SizedBox(width: 520, child: GlobalSearchField());
              },
            ),
          ),
        ),
      ),
      GoRoute(path: '/viewer/:id', builder: (_, s) => Text('viewer ${s.pathParameters['id']}')),
      GoRoute(path: '/search', builder: (_, s) => Text('search ${s.uri.queryParameters['q']}')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [searchApiProvider.overrideWithValue(api), currentUserProvider.overrideWith((ref) => null)],
      child: MaterialApp.router(theme: ThemeData(extensions: [PspfTokens.light]), routerConfig: router),
    ),
  );
  return (router, api);
}

void main() {
  testWidgets('typing shows live suggestions; arrow + Enter opens the highlighted record', (tester) async {
    final (router, api) = await _pump(tester);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'pay');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(api.queries, ['pay']);
    expect(find.text('RECORDS'), findsOneWidget);
    expect(find.text('FOLDERS'), findsOneWidget);
    expect(find.textContaining('Search all records for'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.toString(), '/viewer/8');
  });

  testWidgets('Enter with nothing highlighted opens the full search for the query', (tester) async {
    final (router, _) = await _pump(tester);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'claim 42');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final uri = router.routeInformationProvider.value.uri;
    expect(uri.path, '/search');
    expect(uri.queryParameters['q'], 'claim 42');
  });

  testWidgets('typed text survives a rebuild of the app bar', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'member 7788');
    final container = ProviderScope.containerOf(tester.element(find.byType(GlobalSearchField)));
    container.read(_rebuildTick.notifier).state++;
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'member 7788'), findsOneWidget);
  });

  testWidgets('a one-character query does not hit the server', (tester) async {
    final (_, api) = await _pump(tester);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'p');
    await tester.pump(const Duration(milliseconds: 400));
    expect(api.queries, isEmpty);
    expect(find.text('Keep typing to search records…'), findsOneWidget);
  });
}
