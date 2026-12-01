import 'package:flutter_test/flutter_test.dart';
import 'package:klasify/services/api_endpoint_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const defaultUrl = 'http://192.168.1.67/klasify-api';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('normalize', () {
    test('adds the API path when only a host is pasted', () {
      expect(
        ApiEndpointStore.normalize('https://demo.ngrok-free.app'),
        'https://demo.ngrok-free.app/klasify-api',
      );
    });

    test('trims space and trailing slashes', () {
      expect(
        ApiEndpointStore.normalize('  https://demo.ngrok-free.app/  '),
        'https://demo.ngrok-free.app/klasify-api',
      );
      expect(
        ApiEndpointStore.normalize('https://demo.ngrok-free.app/klasify-api/'),
        'https://demo.ngrok-free.app/klasify-api',
      );
    });

    test('keeps an existing path untouched', () {
      expect(
        ApiEndpointStore.normalize('https://api.example.com/v1'),
        'https://api.example.com/v1',
      );
    });

    test('leaves unusable input alone so validation can explain it', () {
      expect(ApiEndpointStore.normalize('not a url'), 'not a url');
      expect(ApiEndpointStore.normalize('   '), '');
    });
  });

  group('validation', () {
    test('accepts absolute HTTPS addresses', () {
      expect(
        ApiEndpointStore.validationError('https://demo.ngrok-free.app/klasify-api'),
        isNull,
      );
    });

    test('explains missing scheme, missing host and stray query parts', () {
      expect(ApiEndpointStore.validationError(''), isNotNull);
      expect(ApiEndpointStore.validationError('not a url'), isNotNull);
      expect(ApiEndpointStore.validationError('ftp://example.com'), isNotNull);
      expect(ApiEndpointStore.validationError('https://'), isNotNull);
      expect(
        ApiEndpointStore.validationError('https://example.com/klasify-api?x=1'),
        isNotNull,
      );
    });

    test('release policy rejects plain HTTP unless explicitly relaxed', () {
      expect(
        ApiEndpointStore.validationError(
          'http://192.168.1.67/klasify-api',
          requireHttps: true,
        ),
        isNotNull,
      );
      expect(
        ApiEndpointStore.validationError(
          'http://192.168.1.67/klasify-api',
          requireHttps: false,
        ),
        isNull,
      );
      expect(
        ApiEndpointStore.validationError(
          'https://demo.ngrok-free.app/klasify-api',
          requireHttps: true,
        ),
        isNull,
      );
    });
  });

  group('persistence', () {
    test('saves, reloads on a new instance, and resets', () async {
      final store = ApiEndpointStore(defaultUrl: defaultUrl);
      await store.load();
      expect(store.current, defaultUrl);
      expect(store.isCustom, isFalse);

      await store.save('https://demo.ngrok-free.app/');
      expect(store.current, 'https://demo.ngrok-free.app/klasify-api');
      expect(store.isCustom, isTrue);

      final reloaded = ApiEndpointStore(defaultUrl: defaultUrl);
      await reloaded.load();
      expect(reloaded.current, 'https://demo.ngrok-free.app/klasify-api');

      await reloaded.reset();
      expect(reloaded.current, defaultUrl);
      expect(reloaded.isCustom, isFalse);

      final afterReset = ApiEndpointStore(defaultUrl: defaultUrl);
      await afterReset.load();
      expect(afterReset.current, defaultUrl);
    });

    test('a stored address that fails policy is dropped', () async {
      SharedPreferences.setMockInitialValues({
        ApiEndpointStore.preferencesKey: 'not a url',
      });
      final store = ApiEndpointStore(defaultUrl: defaultUrl);
      await store.load();
      expect(store.current, defaultUrl);
    });

    test('save rejects unusable input without changing the current value',
        () async {
      final store = ApiEndpointStore(defaultUrl: defaultUrl);
      await expectLater(
        store.save('not a url'),
        throwsA(isA<ApiEndpointException>()),
      );
      expect(store.current, defaultUrl);
    });

    test('notifies listeners on save and reset', () async {
      final store = ApiEndpointStore(defaultUrl: defaultUrl);
      var changes = 0;
      store.addListener(() => changes++);

      await store.save('https://demo.ngrok-free.app/klasify-api');
      expect(changes, 1);

      await store.reset();
      expect(changes, 2);
    });
  });

  test('hostLabel is the host of the effective address', () async {
    final store = ApiEndpointStore(defaultUrl: defaultUrl);
    expect(store.hostLabel, '192.168.1.67');

    await store.save('https://demo.ngrok-free.app/klasify-api');
    expect(store.hostLabel, 'demo.ngrok-free.app');
  });
}
