#!/bin/bash

cd "$(dirname "$0")/.." || exit

FIREBASE_ANALYTICS_WITHOUT_ADID=true fvm flutter build ipa --release --obfuscate --split-debug-info=./build/stag_dysm_ios --flavor staging -t lib/main_staging.dart
