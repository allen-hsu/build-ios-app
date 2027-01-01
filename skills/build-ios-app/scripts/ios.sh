#!/bin/bash
# Builds and tests the app in this folder. One plain command per step, short answers.
#
#   bash scripts/ios.sh check                  do the texts compile? Seconds, no simulator
#   bash scripts/ios.sh core [filter]          tests of Core/ on the Mac. Seconds, no simulator
#   bash scripts/ios.sh build                  app and tests for the simulator
#   bash scripts/ios.sh test Class[/method]…   already built tests, on one simulator
#   bash scripts/ios.sh sheet [part of a name] joins the pictures in shots/ so that you can read many at once
#   bash scripts/ios.sh strings [ja …] [file]  new texts into the catalogue, and what has no translation yet
#   bash scripts/ios.sh release                the version for a real iPhone, unsigned
#   bash scripts/ios.sh device [number]        which simulator it uses, or chooses one. It is remembered
#   bash scripts/ios.sh remove                 takes the app and its test runner off the simulator
#
# LIMIT=<seconds> stops a step that hangs (480).
# Only one build or test runs at a time on this Mac: IOS_LOCK names the lock file that others use, too.
cd "$(dirname "$0")/.." || exit 1
P=$(/bin/ls -d *.xcodeproj | head -1); N=${P%.xcodeproj}; B=.build-ios; LIMIT=${LIMIT:-480}; LOCK=${IOS_LOCK:-/tmp/ios-simulator.lock}
[ -n "$N" ] || { echo "There is no .xcodeproj in this folder."; exit 1; }
mkdir -p $B shots
ID=$(sed -n 's/^APP_IDENTIFIER *= *//p' Support/App.xcconfig | tr -d ' ')

# The simulator by its number, because a name can fit several. The one that runs, else the newest iPhone.
# With several running, somebody else may be using one: then it does not guess.
device() {
  local d=${DEVICE:-$(cat $B/device 2>/dev/null)}
  [ -n "$d" ] || d=$(xcrun simctl list -j devices available | python3 -c '
import json, sys
all = [(d, tuple(int(n) for n in r.rsplit("iOS-", 1)[1].split("-"))) for r, ds in json.load(sys.stdin)["devices"].items() if "iOS-" in r for d in ds if ".iPhone-" in d["deviceTypeIdentifier"]]
on = [d for d, _ in all if d["state"] == "Booted"]
if len(on) > 1: sys.exit("Several simulators run. Choose one, with bash scripts/ios.sh device <number>:\n" + "\n".join("  " + d["udid"] + "  " + d["name"] for d in on))
if not all: sys.exit("No iPhone simulator is installed. In Xcode: Settings, Components.")
print((on or [max(all, key=lambda x: (x[1], "Duo" not in x[0]["deviceTypeIdentifier"]))[0]])[0]["udid"])')
  [ -n "$d" ] && echo "$d" | tee $B/device
}
# Runs a command and stops it after LIMIT seconds. It only ever stops the process it started itself.
limited() {
  "$@" & local p=$! r; ( for ((i = 0; i < LIMIT; i += 2)); do sleep 2; kill -0 $p 2>/dev/null || exit 0; done
    echo "STOPPED after $LIMIT s. Split the step, or look at the log for what it waits for."; kill $p; sleep 5; kill -9 $p 2>/dev/null ) & local w=$!
  wait $p; r=$?; kill $w 2>/dev/null; wait $w 2>/dev/null; return $r
}
# What changed after the last build, so that nobody tests or looks at something old
stale() { [ -e $B/built ] || { echo "Not built yet: bash scripts/ios.sh build"; return; }
  local f; f=$(find App Core Tests UITests Support -type f -newer $B/built ! -name .DS_Store | head -5); [ -z "$f" ] || echo "NOTE: changed after the last build, not in this run:" $f; }
# One at a time. A second xcodebuild on the same simulator breaks the first.
alone() {
  exec 9>>"$LOCK"
  lockf -s -t 0 9 && return
  echo "Waiting: another build or test runs on this Mac."
  # Not "lockf 9": with an open file it keeps a processor core busy for as long as it waits
  until lockf -s -t 0 9; do sleep 5; done
}
x() { limited xcodebuild "$@" -project "$P" -scheme "$N" -derivedDataPath "$B" 9>&-; }

case "$1" in
check)
  SDK=$(xcrun --sdk iphonesimulator --show-sdk-path); F="$(xcrun --sdk iphonesimulator --show-sdk-platform-path)/Developer"
  T=(-sdk "$SDK" -target arm64-apple-ios17.0-simulator -swift-version 5 -D DEBUG -parse-as-library)
  find App Core -name '*.swift' -print0 | xargs -0 xcrun swiftc "${T[@]}" -typecheck -module-name "$N" & a=$!
  find UITests -name '*.swift' -print0 | xargs -0 xcrun swiftc "${T[@]}" -typecheck -module-name UITests -F "$F/Library/Frameworks" -F "$SDK/Developer/Library/Frameworks" -I "$F/usr/lib" & b=$!
  wait $a; a=$?; wait $b; b=$?; [ $a = 0 ] && echo "app: fine"; [ $b = 0 ] && echo "screen tests: fine"; exit $((a | b));;
core)
  shift; swift test ${1:+--filter "$1"} > $B/core.log 2>&1; r=$?
  sed -E $'s/\x1b\\[[0-9;]*m//g' $B/core.log | sed "s|^$(pwd -P)/||" | grep -E "^[^ ]+\.swift:[0-9:]+ error:|Executed [1-9][0-9]* test|Fatal error" | sort -u | cut -c1-400 | head -40
  grep -qE "Executed [1-9]|error:" $B/core.log || echo "No test ran."; exit $r;;
build)
  alone; D=$(device); [ -n "$D" ] || exit 1
  touch $B/started; x build-for-testing -destination "platform=iOS Simulator,id=$D" > $B/build.log 2>&1; r=$?
  grep -E "error:|warning: |STOPPED|TEST BUILD" $B/build.log | grep -vE "^/Applications|^ *\||appintentsmetadata" | sort -u | cut -c1-400 | head -40; [ $r = 0 ] && mv $B/started $B/built; exit $r;;
test)
  shift; [ $# -gt 0 ] || { echo "Name the tests: a class of Tests/ or UITests/, with /method if you like."; exit 1; }
  O=(); for t in "$@"; do
    if grep -rqE "class ${t%%/*}\b" UITests; then O+=("-only-testing:${N}UITests/$t")
    elif grep -rqE "class ${t%%/*}\b" Tests; then O+=("-only-testing:${N}Tests/$t"); else echo "No test class ${t%%/*} in Tests/ or UITests/."; exit 1; fi; done
  alone; D=$(device); [ -n "$D" ] || exit 1
  run() { x test-without-building -destination "platform=iOS Simulator,id=$D" -parallel-testing-enabled NO -test-timeouts-enabled YES \
    -default-test-execution-time-allowance "$LIMIT" -maximum-test-execution-time-allowance "$LIMIT" -collect-test-diagnostics never "$@"; }
  # The first process after an install sends purchases to Apple's own servers, although the test shop is open:
  # a sign-in window appears and the test never ends. From the second process on it works. So one empty test goes first.
  if [[ " $* " == *" PurchaseTests"* ]] && { [ ! $B/shop -nt $B/built ] || ! xcrun simctl get_app_container "$D" "$ID" >/dev/null 2>&1; }; then
    run "-only-testing:${N}Tests/PurchaseTests/testTheShopOpens" > $B/first.log 2>&1 && touch $B/shop; fi
  stale
  # Every result appears when it is there, so a run that is stopped still says how far it came
  : > $B/test.log; tail -f $B/test.log 9>&- > >(awk '/error:|Test Case .*(passed|failed)|AUDIT|NOTE|STOPPED|crashed|\*\* TEST/ && n++ < 80 { print substr($0, 1, 400); fflush() }') & T=$!; trap 'kill $T 2>/dev/null' EXIT
  run "${O[@]}" >> $B/test.log 2>&1; r=$?; sleep 1
  grep -q "^STOPPED" $B/test.log && { t=$(grep -oE "Test Case .* started" $B/test.log | tail -1); echo "Where: ${t:-before the first test}"; }
  [ $r = 0 ] || echo "The whole log: $B/test.log"; exit $r;;
sheet)
  [ -e $B/built ] && old=$(find shots -maxdepth 1 -name '*.png' ! -newer $B/built | sed 's|.*/||' | sort | head -20) && [ -n "$old" ] && echo "Older than the last build, take them again:" $old
  exec swift scripts/sheet.swift "$2";;
strings) shift; stale; exec python3 scripts/strings.py "$N" "$B" "$@";;
release)
  alone; x build -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO > $B/release.log 2>&1; r=$?
  grep -E "error:|STOPPED|BUILD (SUCCEEDED|FAILED)" $B/release.log | sort -u | cut -c1-400 | head -20; exit $r;;
device) [ -z "$2" ] || echo "$2" > $B/device; D=$(device); [ -n "$D" ] || exit 1; xcrun simctl list devices | grep "$D";;
remove) alone; D=$(device); [ -n "$D" ] || exit 1; for i in "$ID" "$ID.uitests.xctrunner"; do xcrun simctl uninstall "$D" "$i" && echo "removed: $i"; done;;
*) sed -n '2,16p' "$0";;
esac
