#!/bin/bash

cd "$(dirname "$0")/.." || exit

FIREBASE_ANALYTICS_WITHOUT_ADID=true fvm flutter build ipa --release --obfuscate --split-debug-info=./build/prod_dysm_ios --flavor production -t lib/main_production.dart
