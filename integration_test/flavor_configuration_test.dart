import 'package:cling/core/config/app_config.dart';
import 'package:cling/features/repository/database_repository.dart';
import 'package:cling/injection.dart';
import 'package:cling/main.dart' as app;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native flavor, Firebase, DI, and local store agree',
      (tester) async {
    final config = AppConfig.current();
    final packageInfo = await PackageInfo.fromPlatform();
    config.validateNativeApplicationId(packageInfo.packageName);
    expect(appFlavor, config.environmentName);
    expect(packageInfo.appName, config.applicationDisplayName);

    // With no authenticated test account, startup initializes Firebase and
    // the local database without reading or writing production user records.
    await app.main();
    // The app can keep scheduled transitions/animations alive after its first
    // frame. Startup assertions do not require the entire widget tree to idle.
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(app.MainApp), findsOneWidget);
    expect(Firebase.app().options.appId,
        config.expectedFirebaseAppIdFor(defaultTargetPlatform));
    expect(getIt.isRegistered<DatabaseRepository>(), isTrue);

    expect(tester.takeException(), isNull);
  });
}
