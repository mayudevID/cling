#!/bin/bash

cd "$(dirname "$0")/.." || exit

fvm flutter build appbundle --release --obfuscate --split-debug-info=./build/appbundle_prod_dysm_android --flavor production -t lib/main_production.dart