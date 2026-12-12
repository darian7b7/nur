#!/usr/bin/env bash
# Runs Nūr's tests as a phone in each of these time zones would: every place in test/world_test.dart
# is checked in its own zone (its clock, its daylight saving, its date line), and the step, light and
# store tests run there too. Usage: tool/world_tests.sh [zone…]   (default: all of them)
set -u
cd "$(dirname "$0")/.."
zones=("$@")
if [ ${#zones[@]} -eq 0 ]; then
  mapfile -t zones < <(grep -oE "tz: '[^']+'" test/world_test.dart | cut -d"'" -f2 | sort -u)
fi
failed=()
for tz in "${zones[@]}"; do
  if [ ! -e "/usr/share/zoneinfo/$tz" ]; then echo "?? $tz: not in this system's zone database"; failed+=("$tz"); continue; fi
  if out=$(TZ="$tz" flutter test test/world_test.dart test/nur_test.dart 2>&1); then
    echo "ok $tz  $(echo "$out" | grep -oE '\+[0-9]+: All tests passed' | tail -1)"
  else
    echo "FAILED $tz"
    echo "$out" | grep -E -A8 '\[E\]' | grep -vE 'package:|dart:|^\s*$' | head -30
    failed+=("$tz")
  fi
done
echo
if [ ${#failed[@]} -eq 0 ]; then echo "All ${#zones[@]} time zones passed."; else echo "Failed in: ${failed[*]}"; exit 1; fi
