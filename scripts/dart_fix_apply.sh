#!/usr/bin/env bash
set -euo pipefail

# Put this script in PROJECT_ROOT/scripts/dart_fix_apply.sh.
# Modes: --dry-run (preview), --apply (default, preserves old behavior),
#        --check (read-only verification). Add --test to execute Flutter tests.

print_usage() {
  cat <<'HELP'
Usage: bash scripts/dart_fix_apply.sh [--dry-run | --apply | --check] [--test]

  --dry-run  Preview selected safe fixes and formatting (no file changes).
  --apply    Apply selected safe fixes, format source, and analyze (default).
  --check    Check formatting and analyze without changing files.
  --test     Also run flutter test when the test/ directory exists.
  -h,--help  Show help.

Run from anywhere. The script locates the Flutter project relative to itself.
Generated Dart files are not formatted or included in the configured fixes.
HELP
}

MODE=apply
RUN_TESTS=false
MODE_SET=false
for arg in "$@"; do
  case "$arg" in
    --dry-run|--apply|--check)
      if [[ "$MODE_SET" == true ]]; then
        echo "ERROR: Only one mode may be selected." >&2
        exit 2
      fi
      MODE="${arg#--}"
      MODE_SET=true
      ;;
    --test) RUN_TESTS=true ;;
    -h|--help) print_usage; exit 0 ;;
    *) echo "ERROR: Unknown argument: $arg" >&2; print_usage >&2; exit 2 ;;
  esac
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
cd "$PROJECT_ROOT"

if [[ ! -f pubspec.yaml || ! -f analysis_options.yaml ]]; then
  echo "ERROR: Expected pubspec.yaml and analysis_options.yaml in $PROJECT_ROOT" >&2
  exit 2
fi

# Prefer the project's FVM environment when installed; otherwise use Dart SDK.
if command -v fvm >/dev/null 2>&1; then
  DART_CMD=(fvm dart)
  FLUTTER_CMD=(fvm flutter)
elif command -v dart >/dev/null 2>&1 && command -v flutter >/dev/null 2>&1; then
  DART_CMD=(dart)
  FLUTTER_CMD=(flutter)
else
  echo 'ERROR: Install FVM, or make both dart and flutter available in PATH.' >&2
  exit 127
fi

if [[ ! -f .dart_tool/package_config.json ]]; then
  echo 'ERROR: Dependencies not resolved. Run: fvm flutter pub get (or flutter pub get).' >&2
  exit 2
fi

# Safe, localized, largely syntax-preserving diagnostics only.
# Do NOT blindly auto-fix unawaited_futures, discarded_futures, type casts,
# lifecycle, exception handling, or other potentially semantic changes.
FIX_CODES=(
  prefer_const_constructors
  prefer_const_constructors_in_immutables
  prefer_const_literals_to_create_immutables
  prefer_const_declarations
  prefer_final_fields
  prefer_final_locals
  prefer_final_in_for_each
  unnecessary_const
  unnecessary_late
  unnecessary_string_interpolations
  avoid_unnecessary_containers
  sized_box_for_whitespace
  use_colored_box
  use_decorated_box
  prefer_is_empty
  prefer_is_not_empty
  prefer_contains
  prefer_spread_collections
  prefer_collection_literals
  use_super_parameters
  unnecessary_import
  unused_import
  duplicate_import
  unnecessary_non_null_assertion
  unnecessary_question_mark
)

# Comma-separated codes: a single analyzer/fix pass instead of dozens.
FIX_CODE_ARG="$(IFS=,; printf '%s' "${FIX_CODES[*]}")"

# Use explicit paths, not 'dart format .', to avoid generated/native/build files.
SOURCE_DIRS=()
for dir in lib test integration_test bin tool; do
  [[ -d "$dir" ]] && SOURCE_DIRS+=("$dir")
done

if ((${#SOURCE_DIRS[@]} == 0)); then
  echo 'ERROR: No Dart source directory found (lib/test/integration_test/bin/tool).' >&2
  exit 2
fi

FORMAT_FILES=()
while IFS= read -r -d '' source_file; do
  FORMAT_FILES+=("$source_file")
done < <(
  find "${SOURCE_DIRS[@]}" \
    \( -type d \( -name generated -o -name .dart_tool -o -name build \) -prune \) -o \
    \( -type f -name '*.dart' \
       ! -name '*.g.dart' \
       ! -name '*.freezed.dart' \
       ! -name '*.gen.dart' \
       ! -name '*.gr.dart' \
       ! -name '*.mocks.dart' \
       ! -name '*.chopper.dart' \
       ! -name '*.config.dart' \
       ! -name '*.swagger.dart' \
       ! -name '*.pb.dart' \
       ! -name '*.pbenum.dart' \
       ! -name '*.pbjson.dart' \
       ! -name '*.pbserver.dart' \
       ! -name 'app_localizations*.dart' \
       -print0 \)
)

if ((${#FORMAT_FILES[@]} == 0)); then
  echo 'ERROR: No non-generated Dart files found to format/check.' >&2
  exit 2
fi

printf 'Project : %s\nMode    : %s\nFiles   : %s Dart source files\n' \
  "$PROJECT_ROOT" "$MODE" "${#FORMAT_FILES[@]}"

if [[ "$MODE" == apply ]] && command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
    echo 'WARNING: Tracked files already have modifications. Consider committing or stashing first.' >&2
  fi
fi

STATUS=0
run_or_record_failure() {
  if ! "$@"; then
    STATUS=1
  fi
}

case "$MODE" in
  dry-run)
    echo '--- Preview: suggested safe fixes ---'
    "${DART_CMD[@]}" fix --dry-run "--code=$FIX_CODE_ARG"
    echo '--- Preview: formatting ---'
    "${DART_CMD[@]}" format --output=none "${FORMAT_FILES[@]}"
    echo 'No changes were applied. Run --check for analyzer validation.'
    ;;
  apply)
    echo '--- Apply selected safe fixes ---'
    "${DART_CMD[@]}" fix --apply "--code=$FIX_CODE_ARG"
    echo '--- Format handwritten Dart sources ---'
    "${DART_CMD[@]}" format "${FORMAT_FILES[@]}"
    echo '--- Analyze (warnings and infos are fatal) ---'
    run_or_record_failure "${DART_CMD[@]}" analyze --fatal-infos
    ;;
  check)
    echo '--- Check Dart formatting (read-only) ---'
    run_or_record_failure "${DART_CMD[@]}" format --output=none --set-exit-if-changed "${FORMAT_FILES[@]}"
    echo '--- Analyze (warnings and infos are fatal) ---'
    run_or_record_failure "${DART_CMD[@]}" analyze --fatal-infos
    ;;
esac

if [[ "$RUN_TESTS" == true ]]; then
  if [[ -d test ]]; then
    echo '--- Flutter tests ---'
    run_or_record_failure "${FLUTTER_CMD[@]}" test
  else
    echo 'INFO: No test/ directory; skipping flutter test.'
  fi
fi

if [[ "$STATUS" -ne 0 ]]; then
  echo 'FAILED: Analyzer, formatting, or tests reported issues. Review them manually.' >&2
  exit "$STATUS"
fi

echo "DONE: $MODE completed successfully."
