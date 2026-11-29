import 'dart:convert';
import 'dart:io';

const firebaseProject = 'cling--money-manager-app';
const expected = {
  'prod': {
    'android': {
      'applicationId': 'com.mayudev.cling',
      'appId': '1:222604788674:android:e009e5927d6ed6e2d9cc5b',
    },
    'ios': {
      'applicationId': 'com.mayudev.cling',
      'appId': '1:222604788674:ios:bc70ad3028cfa0c7d9cc5b',
    },
  },
  'dev': {
    'android': {
      'applicationId': 'com.mayudev.cling.dev',
      'appId': '1:222604788674:android:c6b6c8a26bbf15fcd9cc5b',
    },
    'ios': {
      'applicationId': 'com.mayudev.cling.dev',
      'appId': '1:222604788674:ios:4aa8ed58eb44be6dd9cc5b',
    },
  },
};

final failures = <String>[];

void check(bool condition, String message) {
  if (!condition) failures.add(message);
}

String read(String path) => File(path).readAsStringSync();

bool sameBytes(List<int> first, List<int> second) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}

String plistValue(String plist, String key) {
  final match = RegExp(
    '<key>${RegExp.escape(key)}</key>\\s*<string>(.*?)</string>',
    dotAll: true,
  ).firstMatch(plist);
  if (match == null) throw FormatException('Missing plist key $key');
  return match.group(1)!;
}

void main() {
  final gradle = read('android/app/build.gradle');
  final manifest = read('android/app/src/main/AndroidManifest.xml');
  check(gradle.contains('flavorDimensions "environment"'),
      'Android environment flavor dimension is missing');
  check(gradle.contains('applicationId "com.mayudev.cling"'),
      'Android production application ID changed or is missing');
  check(gradle.contains('applicationIdSuffix ".dev"'),
      'Android development application ID suffix is missing');
  check(manifest.contains('android:label="@string/app_name"'),
      'Android manifest does not use the flavor display-name resource');

  for (final flavor in expected.keys) {
    final androidExpected = expected[flavor]!['android']!;
    final androidPath = 'android/app/src/$flavor/google-services.json';
    if (!File(androidPath).existsSync()) {
      failures.add('Missing $androidPath');
    } else {
      final json = jsonDecode(read(androidPath)) as Map<String, dynamic>;
      check(json['project_info']['project_id'] == firebaseProject,
          '$androidPath has the wrong Firebase project');
      final clients = (json['client'] as List).where((client) {
        final info = client['client_info'];
        return info['android_client_info']['package_name'] ==
            androidExpected['applicationId'];
      }).toList();
      check(clients.length == 1,
          '$androidPath must contain exactly its flavor application ID');
      if (clients.length == 1) {
        check(
          clients.single['client_info']['mobilesdk_app_id'] ==
              androidExpected['appId'],
          '$androidPath has the wrong Firebase App ID',
        );
      }
    }

    final iosExpected = expected[flavor]!['ios']!;
    final iosPath = 'ios/Runner/Firebase/$flavor/GoogleService-Info.plist';
    if (!File(iosPath).existsSync()) {
      failures.add('Missing $iosPath');
    } else {
      final plist = read(iosPath);
      try {
        check(plistValue(plist, 'PROJECT_ID') == firebaseProject,
            '$iosPath has the wrong Firebase project');
        check(plistValue(plist, 'BUNDLE_ID') == iosExpected['applicationId'],
            '$iosPath has the wrong bundle ID');
        check(plistValue(plist, 'GOOGLE_APP_ID') == iosExpected['appId'],
            '$iosPath has the wrong Firebase App ID');
      } on FormatException catch (error) {
        failures.add('$iosPath: $error');
      }
    }

    for (final density in [
      'mdpi',
      'hdpi',
      'xhdpi',
      'xxhdpi',
      'xxxhdpi',
    ]) {
      final path =
          'android/app/src/$flavor/res/mipmap-$density/launcher_icon.png';
      check(File(path).existsSync(), 'Missing $path');
      if (flavor == 'prod' && File(path).existsSync()) {
        final mainIcon = File(
          'android/app/src/main/res/mipmap-$density/launcher_icon.png',
        );
        check(
          sameBytes(mainIcon.readAsBytesSync(), File(path).readAsBytesSync()),
          '$path must remain byte-identical to the existing production icon',
        );
      }
    }
  }

  final project = read('ios/Runner.xcodeproj/project.pbxproj');
  for (final flavor in ['prod', 'dev']) {
    for (final mode in ['Debug', 'Profile', 'Release']) {
      final configuration = '$mode-$flavor';
      check(project.contains('name = "$configuration";'),
          'Missing Xcode build configuration $configuration');
      final scheme = File(
        'ios/Runner.xcodeproj/xcshareddata/xcschemes/$flavor.xcscheme',
      );
      check(scheme.existsSync(), 'Missing shared $flavor Xcode scheme');
      if (scheme.existsSync()) {
        check(
            read(scheme.path).contains('buildConfiguration = "$configuration"'),
            '$flavor scheme does not select $configuration');
      }
    }
  }
  check(
    File('ios/Runner/Assets.xcassets/AppIcon-dev.appiconset/Contents.json')
        .existsSync(),
    'Development iOS AppIcon-dev asset catalog is missing',
  );
  check(!project.contains('GoogleService-Info.plist in Resources'),
      'Firebase plist is still packaged as a static Xcode resource');

  const launchPath = '.vscode/launch.json';
  if (!File(launchPath).existsSync()) {
    failures.add('Missing $launchPath');
  } else {
    final launch = jsonDecode(read(launchPath)) as Map<String, dynamic>;
    final configurations = launch['configurations'] as List<dynamic>;
    const expectedLaunch = [
      ('Cling! — Development (Debug)', 'dev', 'debug'),
      ('Cling! — Development (Profile)', 'dev', 'profile'),
      ('Cling! — Development (Release)', 'dev', 'release'),
      ('Cling! — Production (Debug)', 'prod', 'debug'),
      ('Cling! — Production (Profile)', 'prod', 'profile'),
      ('Cling! — Production (Release)', 'prod', 'release'),
    ];
    check(configurations.length == expectedLaunch.length,
        '$launchPath must contain exactly six flavor launch configurations');
    for (var index = 0;
        index < configurations.length && index < expectedLaunch.length;
        index++) {
      final configuration = configurations[index] as Map<String, dynamic>;
      final (name, flavor, mode) = expectedLaunch[index];
      check(configuration['name'] == name,
          'Launch configuration $index must be named "$name"');
      check(configuration['program'] == 'lib/main.dart',
          '${configuration['name']} must use lib/main.dart');
      check(configuration['flutterMode'] == mode,
          '${configuration['name']} must use $mode mode');
      check(
          configuration['toolArgs'] is List &&
              (configuration['toolArgs'] as List).join(' ') ==
                  '--flavor $flavor',
          '${configuration['name']} must select flavor $flavor');
    }
    check(
        configurations.isNotEmpty &&
            configurations.first['name'] == 'Cling! — Development (Debug)',
        'Development Debug must be the first VS Code launch configuration');
  }
  const settingsPath = '.vscode/settings.json';
  if (File(settingsPath).existsSync()) {
    final settings = jsonDecode(read(settingsPath)) as Map<String, dynamic>;
    check(settings['dart.flutterSdkPath'] == '.fvm/flutter_sdk',
        '$settingsPath must point to the portable FVM SDK symlink');
  }
  final devEntitlements = read('ios/Runner/dev.entitlements');
  check(
      !devEntitlements.contains('application-groups') &&
          !devEntitlements.contains('keychain-access-groups'),
      'Development entitlements must not share production app or keychain groups');
  final devInfoPlist = read('ios/Runner/Info-dev.plist');
  for (final key in [
    'FirebaseAnalyticsCollectionEnabled',
    'FirebaseCrashlyticsCollectionEnabled',
    'FirebaseMessagingAutoInitEnabled',
  ]) {
    check(
        RegExp('<key>${RegExp.escape(key)}</key>\\s*<false/>')
            .hasMatch(devInfoPlist),
        'Development iOS Info.plist must disable $key natively');
  }
  check(project.contains('INFOPLIST_FILE = Runner/Info-dev.plist;'),
      'Development Xcode configurations must select the telemetry-safe plist');
  check(
      project.contains(
              'Production debug Crashlytics symbol upload is disabled') &&
          project.contains('Development Crashlytics symbol upload is disabled'),
      'iOS flavor dSYM upload policy is incomplete');
  final androidGradle = read('android/app/build.gradle');
  check(
      androidGradle
          .contains("name.startsWith('uploadCrashlyticsMappingFileDev')"),
      'Android development Crashlytics mapping uploads must be disabled');
  final firebaseCli = jsonDecode(read('firebase.json')) as Map<String, dynamic>;
  final iosBuildConfigs = firebaseCli['flutter']['platforms']['ios']
      ['buildConfigurations'] as Map<String, dynamic>;
  check(iosBuildConfigs['Debug-prod']['uploadDebugSymbols'] == false,
      'Production debug dSYM upload must remain disabled');
  for (final config in ['Debug-dev', 'Profile-dev', 'Release-dev']) {
    check(iosBuildConfigs[config]['uploadDebugSymbols'] == false,
        '$config must not upload Crashlytics symbols');
  }

  final flavorOptions = read('lib/core/config/app_config.dart');
  for (final config in expected.entries) {
    for (final platform in config.value.entries) {
      check(
        flavorOptions.contains(platform.value['appId']!),
        'Dart flavor configuration is missing ${config.key}/${platform.key} Firebase App ID',
      );
      check(
        flavorOptions.contains(platform.value['applicationId']!),
        'Dart flavor configuration is missing ${config.key}/${platform.key} application ID',
      );
    }
  }

  if (failures.isEmpty) {
    stdout.writeln(
        'PASS: flavor files, identifiers, schemes, and Firebase mappings agree.');
  } else {
    for (final failure in failures) {
      stderr.writeln('FAIL: $failure');
    }
    exitCode = 1;
  }
}
