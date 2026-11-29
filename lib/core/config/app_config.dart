import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

import '../../firebase/firebase_options_dev.dart';
import '../../firebase/firebase_options_prod.dart';
import 'app_flavor.dart';

class AppConfig {
  const AppConfig._(this.flavor);

  factory AppConfig.fromNativeFlavor(String? nativeFlavor) =>
      AppConfig._(AppFlavor.fromNative(nativeFlavor));

  final AppFlavor flavor;

  bool get isProduction => flavor == AppFlavor.prod;
  bool get isDevelopment => flavor == AppFlavor.dev;
  String get environmentName => flavor.name;

  String get applicationDisplayName => switch (flavor) {
        AppFlavor.prod => 'Cling!',
        AppFlavor.dev => '(DEV) Cling!',
      };

  String get expectedApplicationId => switch (flavor) {
        AppFlavor.prod => 'com.mayudev.cling',
        AppFlavor.dev => 'com.mayudev.cling.dev',
      };

  FirebaseOptions firebaseOptionsFor(TargetPlatform platform) {
    final options = switch (flavor) {
      AppFlavor.prod => FirebaseOptionsProd.forPlatform(platform),
      AppFlavor.dev => FirebaseOptionsDev.forPlatform(platform),
    };
    validateFirebaseAppId(options.appId, platform);
    if (platform == TargetPlatform.iOS &&
        options.iosBundleId != expectedApplicationId) {
      throw StateError(
        'Firebase iOS bundle ID ${options.iosBundleId} does not match '
        '$expectedApplicationId for $environmentName.',
      );
    }
    return options;
  }

  String expectedFirebaseAppIdFor(TargetPlatform platform) =>
      firebaseOptionsFor(platform).appId;

  void validateNativeApplicationId(String actualApplicationId) {
    if (actualApplicationId != expectedApplicationId) {
      throw StateError(
        'Native application ID $actualApplicationId does not match '
        '$expectedApplicationId for $environmentName.',
      );
    }
  }

  void validateFirebaseAppId(String actualAppId, TargetPlatform platform) {
    final expected = switch (flavor) {
      AppFlavor.prod => switch (platform) {
          TargetPlatform.android =>
            '1:222604788674:android:e009e5927d6ed6e2d9cc5b',
          TargetPlatform.iOS => '1:222604788674:ios:bc70ad3028cfa0c7d9cc5b',
          _ => throw UnsupportedError(
              'Firebase is not configured for $platform.',
            ),
        },
      AppFlavor.dev => switch (platform) {
          TargetPlatform.android =>
            '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b',
          TargetPlatform.iOS => '1:222604788674:ios:4aa8ed58eb44be6dd9cc5b',
          _ => throw UnsupportedError(
              'Firebase is not configured for $platform.',
            ),
        },
    };
    if (actualAppId != expected) {
      throw StateError(
        'Firebase App ID $actualAppId does not match $expected '
        'for $environmentName on $platform.',
      );
    }
  }

  static AppConfig current() => AppConfig.fromNativeFlavor(appFlavor);
}
