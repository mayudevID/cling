# Cling! - Money Management App

"Manage Your Money, Reach Your Goals, and Thrive."

<img src="assets/cover.jpg" alt="Cover Cling!" style="width:700px;">

## About

Cling! is money tracking app that helps users manage their finances and keep track of their expenses. It provides a range of features and tools to help individuals and businesses stay on top of their financial health. 

Creating and sticking to a budget can be a daunting task. Many individuals struggle to establish realistic budgets and find it challenging to track their expenses and adjust their spending habits accordingly.

Made by [Flutter](https://flutter.dev/)

App design by [Raissa Gabriella Putri](https://www.linkedin.com/in/raissagabriella/)

## Build flavors

Cling! uses one Flutter codebase and one entry point (`lib/main.dart`). The native build flavor is the environment source: `prod` is production and `dev` is development. The Dart bootstrap fails if the native flavor or installed application ID does not match.

| Flavor | Android application ID | iOS bundle ID | Display name |
| --- | --- | --- | --- |
| `prod` | `com.mayudev.cling` | `com.mayudev.cling` | Cling! |
| `dev` | `com.mayudev.cling.dev` | `com.mayudev.cling.dev` | (DEV) Cling! |

Both app IDs are distinct, so the apps have separate operating system sandboxes, SQLite database files, SharedPreferences, and Firebase Auth persistence. Production continues to use the existing `cling_database.db` filename and migration behavior.

### Firebase configuration

The registered Firebase apps are in project `cling--money-manager-app`:

| Flavor | Android Firebase App ID | iOS Firebase App ID |
| --- | --- | --- |
| `prod` | `1:222604788674:android:e009e5927d6ed6e2d9cc5b` | `1:222604788674:ios:bc70ad3028cfa0c7d9cc5b` |
| `dev` | `1:222604788674:android:c6b6c8a26bbf15fcd9cc5b` | `1:222604788674:ios:4aa8ed58eb44be6dd9cc5b` |

Native configuration lives in `android/app/src/prod/google-services.json`, `android/app/src/dev/google-services.json`, and `ios/Runner/Firebase/{prod,dev}/GoogleService-Info.plist`. Dart options live in `lib/firebase/firebase_options_{prod,dev}.dart`; `firebase.json` and the per-flavor iOS Firebase app ID metadata mirror these registrations. The Xcode build phase copies exactly one iOS plist into the built app as `GoogleService-Info.plist` for the selected configuration.

The two flavors use separate Firebase app registrations but the same Firebase project. Authentication, Firestore, Storage, and other project resources are shared. A dev sign-in can reach the same account and data as production if the user uses that account. No Firestore paths or production records are changed for flavoring. Use separate Firebase projects and rules for actual backend isolation. No Firebase Emulator Suite is active in app builds; tests that need Firebase should use emulators or fakes.

The development Android manifest disables Crashlytics and Analytics collection and FCM auto-init. The development iOS `Info-dev.plist` disables the same native collection and auto-init before Dart starts. Dart also keeps Crashlytics collection off in every dev build. Production keeps its existing behavior: Crashlytics is off for debug and on for profile/release. Android dev mapping uploads and iOS dev dSYM uploads are disabled; production profile/release uploads use the production Firebase app. No remote upload was executed as part of local validation. The app currently does not call Firebase Analytics or Messaging APIs.

If a registered config needs refreshing, retrieve the existing app with Firebase CLI `firebase apps:sdkconfig` and validate its app ID/package mapping before replacing the matching file. Do not create another Firebase app to replace a missing file. Do not put service account credentials in this repository.

### Android setup and commands

Use the Flutter version pinned in `.fvmrc` (Flutter 3.41.1) through FVM. The Kotlin Gradle plugin in this checkout needs JDK 17; Flutter currently prefers the Android Studio bundled JDK on many machines, so configure Flutter once with the installed JDK 17 path:

```bash
fvm flutter config --jdk-dir="<path-to-jdk-17>"
fvm flutter doctor -v
```

The repository does not pin a machine-specific JDK path. Use an installed JDK 17 and verify the selected runtime with `fvm flutter doctor -v`; Gradle 8.12 and the Kotlin Gradle plugin 2.3.21 are the checked-in toolchain.

Gradle is pinned to 8.12 and configured with a 4 GB heap for Flutter engine dependency transforms. Run from the repository root:

```bash
fvm flutter run --flavor prod
fvm flutter run --flavor dev

fvm flutter build apk --debug --flavor prod
fvm flutter build apk --debug --flavor dev
fvm flutter build apk --profile --flavor prod
fvm flutter build apk --profile --flavor dev
fvm flutter build apk --release --flavor prod
fvm flutter build apk --release --flavor dev
fvm flutter build appbundle --release --flavor prod
```

`prod` release signing uses the existing local `android/key.properties` and keystore; no signing secrets belong in Git. Production release builds fail if that signing setup is absent. Development release variants deliberately use the standard local Android debug key and are for internal/testing distribution only. Debug and profile variants use debug signing.

Flutter 3.41.1 includes the `integration_test` plugin in the generated Android plugin registrant for release variants, so the release dependency remains to avoid editing generated source or breaking supported integration tests. The release dependency excludes the SDK plugin's AndroidX test runner, rules, and Espresso groups. APK DEX inspection found no `integration_test` or `androidx.test` classes in either release artifact after R8 shrinking; debug integration tests keep the full test dependency graph. Recheck after a Flutter upgrade that removes the release registrant requirement.

### iOS setup and commands

The shared Xcode schemes are `prod` and `dev`; each has Debug, Profile, and Release configurations. Use CocoaPods and Xcode installed through the normal Apple development setup. Run `fvm flutter pub get`, then `pod install` from `ios/` after dependency or Podfile changes. The iOS minimum target is 15.0, matching the installed Firebase Flutter plugin podspecs. Devices below iOS 15 cannot install future builds of this app; users on older iOS versions need a supported OS to upgrade.

The checked-in pod lock was generated by CocoaPods 1.16.2; this machine has CocoaPods 1.17.0. The installed FlutterFire packages request Firebase iOS SDK 12.19.3, but the refreshed CocoaPods CDN index lists FirebaseAnalytics only through 12.19.0 and returns 404 for the 12.19.3 podspec. `pod install --repo-update` therefore cannot reconcile the stale 12.12.0 lock, and a targeted `pod update Firebase` also fails. The lock was preserved; do not pin older native pods to bypass the plugin requirements. FlutterFire 13.1.0 loosens the Analytics pod requirement but needs Flutter 3.44+, while this project pins FVM Flutter 3.41.1. A local Flutter 3.47.9 Swift Package Manager build experiment also failed in Xcode package validation because generated FlutterFire plugin package targets were empty or missing referenced source/resource paths; no SPM migration was retained. iOS installation and compilation remain blocked pending a supported FlutterFire/toolchain and native SDK resolution.

```bash
fvm flutter run --flavor prod
fvm flutter run --flavor dev

fvm flutter build ios --simulator --debug --flavor prod
fvm flutter build ios --simulator --debug --flavor dev
fvm flutter build ios --profile --no-codesign --flavor prod
fvm flutter build ios --profile --no-codesign --flavor dev
fvm flutter build ios --release --no-codesign --flavor prod
fvm flutter build ios --release --no-codesign --flavor dev
fvm flutter build ipa --flavor prod --release
fvm flutter build ipa --flavor dev --release
```

Production keeps the existing signing team and `group.com.mayudev.cling.onesignal` entitlement. No OneSignal Flutter SDK or code reference was found, but the production entitlement is retained for compatibility. Development does not claim that group. Register `com.mayudev.cling.dev` with Apple and provision its own signing profile before signed installs/distribution; enable a separate development App Group only if an integration later requires one. Push/APNs, associated domains, and provisioning are not fabricated here. Signed production distribution continues to require the existing Apple team/profile setup.

### VS Code Run and Debug

Open Run and Debug and select one of the six `Cling! — Development/Production (Debug/Profile/Release)` configurations. Development Debug is first. They all use `lib/main.dart`, the native `dev` or `prod` flavor, and the selected Flutter device; no extra Dart defines are used. Workspace settings use the portable `.fvm/flutter_sdk` symlink. Debug supports hot reload and hot restart. Profile and release require a supported physical device for normal performance and distribution checks; simulator support depends on Flutter/Xcode and is not equivalent to a signed device install.

### Launcher icons

Production launcher icon files are preserved byte-for-byte. The checked-in Core Image script creates `logo_png_dev.png` as a grayscale copy of the source at `lib/resources/images_png/logo_png.png` (the former `lib/resources/images/logo_png.png` path does not exist in this checkout). `flutter_launcher_icons-dev.yaml` then generates Android resources under `src/dev/res` and the separate `AppIcon-dev` asset catalog. Android alpha is retained; iOS generation removes alpha and composites on white for the opaque App Store icon.

```bash
swift scripts/generate_dev_icons.swift
dart run flutter_launcher_icons
```

The generator finds only the checked-in `dev` flavor config and updates only development icons. It does not redraw the logo or overwrite production icon sets.

### Tests and configuration validation

```bash
fvm flutter analyze
fvm flutter test
fvm dart run tool/validate_flavors.dart

fvm flutter test integration_test/flavor_configuration_test.dart --flavor prod -d <device-id>
fvm flutter test integration_test/flavor_configuration_test.dart --flavor dev -d <device-id>
```

The integration test uses no authenticated test account; Firebase initialization is local, and it checks the native package, Firebase app ID, GetIt registrations, and local database startup. Do not sign into a real production account during integration testing.

Firebase Messaging is included as a dependency, but this app currently has no messaging token, permission, refresh-listener, or push-handling flow. Dev native configuration disables FCM auto-init to prevent automatic registration. For a future authorized dev push test, use a dev-signed build and test device, explicitly enable `FirebaseMessaging.instance.setAutoInitEnabled(true)`, request permission, obtain that dev installation's token, and send only a test message to that token through the owner-approved Firebase console. Keep production tokens and real user devices out of the test. Do not interpret the current app as push-ready until that explicit client flow is implemented and verified. Production keeps the prior native auto-init behavior.

For device verification, install both APKs or simulator apps side by side, check the labels and icons, create separate local test records, and confirm they do not appear in the other app. Verify a production upgrade against a disposable copy of a production-shaped database before distribution. Check push registration only with test devices and the separately provisioned dev app. No device or simulator visual check is implied by a successful build.

### Troubleshooting

- If Flutter reports a Kotlin Java-version parsing error containing the Android Studio JDK version, point Flutter at JDK 17 with `flutter config --jdk-dir` and confirm it with `flutter doctor -v`.
- If Gradle runs out of heap during Jetifier transforms, confirm `android/gradle.properties` keeps `org.gradle.jvmargs=-Xmx4G`.
- If Google Services reports no matching client, compare the selected `src/<flavor>/google-services.json` package and App ID to the table above. Do not restore a root-level fallback.
- If iOS Firebase startup uses the wrong app, inspect the selected scheme/configuration and the packaged `GoogleService-Info.plist`; avoid running `flutter clean` between flavors.
- Signed iOS builds require the matching bundle ID, Apple Developer registration, profile, certificate, and any applicable APNs/App Group capabilities.
