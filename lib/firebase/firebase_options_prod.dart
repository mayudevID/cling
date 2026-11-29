import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

abstract final class FirebaseOptionsProd {
  static FirebaseOptions forPlatform(TargetPlatform platform) =>
      switch (platform) {
        TargetPlatform.android => const FirebaseOptions(
            apiKey: 'AIzaSyCdADhxMLnDk_bKxlWk0SzTE8c3igtn07k',
            appId: '1:222604788674:android:e009e5927d6ed6e2d9cc5b',
            messagingSenderId: '222604788674',
            projectId: 'cling--money-manager-app',
            storageBucket: 'cling--money-manager-app.firebasestorage.app',
          ),
        TargetPlatform.iOS => const FirebaseOptions(
            apiKey: 'AIzaSyC3jV12G9yKgrfEDD_PytkrVUu1HPPUyQE',
            appId: '1:222604788674:ios:bc70ad3028cfa0c7d9cc5b',
            messagingSenderId: '222604788674',
            projectId: 'cling--money-manager-app',
            storageBucket: 'cling--money-manager-app.firebasestorage.app',
            iosClientId:
                '222604788674-o2je28elurns2l6a01k08tbvdk70r2bd.apps.googleusercontent.com',
            iosBundleId: 'com.mayudev.cling',
          ),
        _ => throw UnsupportedError(
            'Firebase production configuration is unavailable for $platform.',
          ),
      };
}
