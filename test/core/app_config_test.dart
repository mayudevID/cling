import 'package:cling/core/config/app_config.dart';
import 'package:cling/core/config/app_flavor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFlavor', () {
    test('resolves only native production and development names', () {
      expect(AppFlavor.fromNative('prod'), AppFlavor.prod);
      expect(AppFlavor.fromNative('dev'), AppFlavor.dev);
    });

    test('rejects missing and unsupported native flavors', () {
      expect(() => AppFlavor.fromNative(null), throwsStateError);
      expect(() => AppFlavor.fromNative(''), throwsStateError);
      expect(() => AppFlavor.fromNative('staging'), throwsStateError);
    });
  });

  group('AppConfig', () {
    test('exposes environment properties without build-mode inference', () {
      final prod = AppConfig.fromNativeFlavor('prod');
      final dev = AppConfig.fromNativeFlavor('dev');

      expect(prod.isProduction, isTrue);
      expect(prod.isDevelopment, isFalse);
      expect(prod.environmentName, 'prod');
      expect(prod.applicationDisplayName, 'Cling!');
      expect(prod.expectedApplicationId, 'com.mayudev.cling');

      expect(dev.isProduction, isFalse);
      expect(dev.isDevelopment, isTrue);
      expect(dev.environmentName, 'dev');
      expect(dev.applicationDisplayName, '(DEV) Cling!');
      expect(dev.expectedApplicationId, 'com.mayudev.cling.dev');
    });

    test('resolves all four Firebase application registrations', () {
      final prod = AppConfig.fromNativeFlavor('prod');
      final dev = AppConfig.fromNativeFlavor('dev');

      expect(
        prod.expectedFirebaseAppIdFor(TargetPlatform.android),
        '1:222604788674:android:e009e5927d6ed6e2d9cc5b',
      );
      expect(
        prod.expectedFirebaseAppIdFor(TargetPlatform.iOS),
        '1:222604788674:ios:bc70ad3028cfa0c7d9cc5b',
      );
      expect(
        dev.expectedFirebaseAppIdFor(TargetPlatform.android),
        '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b',
      );
      expect(
        dev.expectedFirebaseAppIdFor(TargetPlatform.iOS),
        '1:222604788674:ios:4aa8ed58eb44be6dd9cc5b',
      );
    });

    test('rejects unknown native IDs and mismatched Firebase App IDs', () {
      final prod = AppConfig.fromNativeFlavor('prod');
      final dev = AppConfig.fromNativeFlavor('dev');

      expect(
        () => prod.validateNativeApplicationId('com.mayudev.cling.dev'),
        throwsStateError,
      );
      expect(
        () => dev.validateNativeApplicationId('com.mayudev.cling'),
        throwsStateError,
      );
      expect(
        () => prod.validateFirebaseAppId(
          '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b',
          TargetPlatform.android,
        ),
        throwsStateError,
      );
      expect(
        () => dev.validateFirebaseAppId(
          '1:222604788674:ios:bc70ad3028cfa0c7d9cc5b',
          TargetPlatform.iOS,
        ),
        throwsStateError,
      );
      expect(
        () => dev.firebaseOptionsFor(TargetPlatform.linux),
        throwsUnsupportedError,
      );
    });

    test('development cannot silently resolve production Firebase options', () {
      final options = AppConfig.fromNativeFlavor('dev')
          .firebaseOptionsFor(TargetPlatform.android);

      expect(options.appId,
          isNot('1:222604788674:android:e009e5927d6ed6e2d9cc5b'));
      expect(options.appId, '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b');
    });
  });
}
