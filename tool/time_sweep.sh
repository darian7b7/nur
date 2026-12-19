#!/usr/bin/env bash
# Nūr's tests at many moments, to find what goes wrong only on some days, at some hours or in some time
# zones. The app, step and widget tests run at every day × hour below in every zone (the tests' clock:
# test/test_clock.dart); the step worlds (simulated people, two weeks around each day) at every day in
# every zone; the world tests, which pick their own days, once per zone. Each run works in its
# own copy of the project, several at once, so the project's own build and package files are untouched.
#
# Usage: tool/time_sweep.sh [jobs]          (default: 8 runs at once)
#        ZONES="UTC Asia/Tokyo" DAYS="2026-06-21" HOURS="6 23" tool/time_sweep.sh   (a part of it)
#        STEP_WORLDS=100 tool/time_sweep.sh   (more simulated people per day: 20 by default)
# Prints each failing run (zone, day, hour) with its first errors; every run's output stays in the folder
# it names at the end. About 35 minutes for all 536 runs on 16 cores.
set -u
cd "$(dirname "$0")/.."
jobs=${1:-8}

# Both hemispheres, both sides of the date line, half-hour offsets, with and without clock changes.
read -r -a zones <<< "${ZONES:-UTC Europe/Berlin America/New_York America/Santiago Pacific/Auckland Pacific/Apia Pacific/Pago_Pago Asia/Kolkata}"
# The clock changes (North America, Europe, South America, New Zealand), the longest and shortest days,
# the year's end, a day in Ramadan, a leap day.
read -r -a days <<< "${DAYS:-2026-03-08 2026-03-29 2026-04-05 2026-06-21 2026-09-27 2026-10-25 2026-11-01 2026-12-21 2026-12-31 2027-02-20 2028-02-29}"
# Before dawn's light ends, late morning, the tests' usual hour, after Maghrib, late at night.
read -r -a hours <<< "${HOURS:-6 10 15 20 23}"
app_tests=(test/nur_test.dart test/situations_test.dart test/premium_test.dart test/night_skies_test.dart test/stress_test.dart)

out=$(mktemp -d "${TMPDIR:-/tmp}/nur-sweep.XXXXXX")
runs=()
for z in "${zones[@]}"; do
  if [ ! -e "/usr/share/zoneinfo/$z" ]; then echo "?? $z: not in this system's zone database"; exit 1; fi
  runs+=("world $z - -")
  for d in "${days[@]}"; do
    runs+=("steps $z $d -")
    for h in "${hours[@]}"; do runs+=("app $z $d $h"); done
  done
done
echo "${#runs[@]} runs, $jobs at once; output in $out"

# One copy of the project per worker: the code, the tests, the assets and the Android sources the tests read.
for w in $(seq 1 "$jobs"); do
  mkdir -p "$out/w$w/android/app/src"
  cp -r lib test assets pubspec.yaml pubspec.lock l10n.yaml analysis_options.yaml "$out/w$w/"
  cp -r android/app/src/main "$out/w$w/android/app/src/"
  (cd "$out/w$w" && flutter pub get --offline > /dev/null 2>&1) || { echo "pub get failed in a copy"; exit 1; }
done

worker() {
  local w=$1 i=0
  for run in "${runs[@]}"; do
    i=$((i + 1))
    [ $(((i - 1) % jobs + 1)) -eq "$w" ] || continue
    read -r kind z d h <<< "$run"
    local name="${kind}_${z//\//-}_${d}_${h}" status
    if [ "$kind" = world ]; then
      (cd "$out/w$w" && TZ="$z" flutter test --concurrency=2 test/world_test.dart) > "$out/$name.log" 2>&1
    elif [ "$kind" = steps ]; then
      (cd "$out/w$w" && TZ="$z" flutter test --dart-define=NUR_DAY="$d" --dart-define=NUR_WORLDS="${STEP_WORLDS:-20}" test/step_worlds_test.dart) > "$out/$name.log" 2>&1
    else
      (cd "$out/w$w" && TZ="$z" flutter test --concurrency=2 --dart-define=NUR_DAY="$d" --dart-define=NUR_HOUR="$h" "${app_tests[@]}") > "$out/$name.log" 2>&1
    fi
    status=$?
    echo "$status $kind $z $d $h" >> "$out/results.$w"
  done
}
for w in $(seq 1 "$jobs"); do worker "$w" & done
wait
rm -rf "$out"/w* # the copies (gigabytes once built): only the outputs are kept

cat "$out"/results.* | sort -k2 > "$out/results"
failed=$(awk '$1 != 0' "$out/results" | wc -l)
while read -r status kind z d h; do
  [ "$status" = 0 ] && continue
  name="${kind}_${z//\//-}_${d}_${h}"
  if [ "$kind" = world ]; then echo "FAILED world tests in $z"; elif [ "$kind" = steps ]; then echo "FAILED step worlds in $z around $d"; else echo "FAILED $z $d ${h}:00"; fi
  if [ "$kind" = steps ]; then
    sed -n '/worlds broke a rule/,/^[0-9][0-9]:[0-9][0-9] /p' "$out/$name.log" | grep -E '^  world|^    ' | cut -c1-220 | head -8
  else
    grep -E '\[E\]$' "$out/$name.log" | sed -E 's/^.*\.dart: //; s/^[0-9]+:[0-9]+ [^:]*: //; s/ \[E\]$//; s/^/    /' | sort -u | head -8
  fi
done < "$out/results"
echo
echo "$(wc -l < "$out/results") runs, $failed failed. Every run's output: $out"
[ "$failed" -eq 0 ]
