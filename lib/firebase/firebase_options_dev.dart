import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

abstract final class FirebaseOptionsDev {
  static FirebaseOptions forPlatform(TargetPlatform platform) =>
      switch (platform) {
        TargetPlatform.android => const FirebaseOptions(
            apiKey: 'AIzaSyCdADhxMLnDk_bKxlWk0SzTE8c3igtn07k',
            appId: '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b',
            messagingSenderId: '222604788674',
            projectId: 'cling--money-manager-app',
            storageBucket: 'cling--money-manager-app.firebasestorage.app',
          ),
        TargetPlatform.iOS => const FirebaseOptions(
            apiKey: 'AIzaSyC3jV12G9yKgrfEDD_PytkrVUu1HPPUyQE',
            appId: '1:222604788674:ios:4aa8ed58eb44be6dd9cc5b',
            messagingSenderId: '222604788674',
            projectId: 'cling--money-manager-app',
            storageBucket: 'cling--money-manager-app.firebasestorage.app',
            iosClientId:
                '222604788674-6d5trap4hee0gultt594g9n81l5lnutj.apps.googleusercontent.com',
            iosBundleId: 'com.mayudev.cling.dev',
          ),
        _ => throw UnsupportedError(
            'Firebase development configuration is unavailable for $platform.',
          ),
      };
}
