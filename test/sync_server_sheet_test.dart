import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klasify/services/api_endpoint_store.dart';
import 'package:klasify/services/api_health.dart';
import 'package:klasify/theme/app_theme.dart';
import 'package:klasify/widgets/sync_server_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const defaultUrl = 'http://192.168.1.67/klasify-api';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openSheet(
    WidgetTester tester,
    ApiEndpointStore store, {
    Future<ApiHealthResult> Function(String)? healthCheck,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showSyncServerSheet(
                  context,
                  store: store,
                  healthCheck: healthCheck,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('saves a normalized address and closes', (tester) async {
    final store = ApiEndpointStore(defaultUrl: defaultUrl);
    await store.load();
    await openSheet(tester, store);

    await tester.enterText(
      find.byType(TextField),
      'https://demo.ngrok-free.app/',
    );
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(store.current, 'https://demo.ngrok-free.app/klasify-api');
    expect(find.text('Save address'), findsNothing);
  });

  testWidgets('refuses an unusable address and keeps the sheet open', (
    tester,
  ) async {
    final store = ApiEndpointStore(defaultUrl: defaultUrl);
    await store.load();
    await openSheet(tester, store);

    await tester.enterText(find.byType(TextField), 'not a url');
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();

    expect(store.current, defaultUrl);
    expect(find.textContaining('Start the address with https://'), findsOneWidget);
    expect(find.text('Save address'), findsOneWidget);
  });

  testWidgets('offers a reachability probe through the injected check', (
    tester,
  ) async {
    final store = ApiEndpointStore(defaultUrl: defaultUrl);
    await store.load();
    await openSheet(
      tester,
      store,
      healthCheck: (_) async => const ApiHealthResult(
        ok: true,
        message: 'Connected · Klasify 1.0.0',
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'https://demo.ngrok-free.app/klasify-api',
    );
    await tester.tap(find.text('Test connection'));
    await tester.pumpAndSettle();

    expect(find.text('Connected · Klasify 1.0.0'), findsOneWidget);
    expect(store.isCustom, isFalse);
  });

  testWidgets('"Use default address" fills the field without writing', (
    tester,
  ) async {
    final store = ApiEndpointStore(defaultUrl: defaultUrl);
    await store.save('https://custom.example/klasify-api');
    await openSheet(tester, store);

    await tester.tap(find.text('Use default address'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, defaultUrl);
    expect(store.current, 'https://custom.example/klasify-api');
  });
}
