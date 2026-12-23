#!/bin/sh
# Builds and runs the tests, in release: all of them, or those that are named.
#   sh tests/run.sh [name ...]      for example: sh tests/run.sh rules picture
# They are built one after another, for they share a cache, and each runs as soon
# as it is built, beside the others. A test passes when it exits with 0 and its
# last line is `ok`; `skip: <reason>` counts as skipped. What one says is in
# nimcache/tests/<name>.log.

cd "$(dirname "$0")/.." || exit 2
kit=../kit/src
export SDL_VIDEO_DRIVER=offscreen SDL_AUDIO_DRIVER=dummy

all=$(ls tests/t*.nim | sed 's|tests/t\(.*\)\.nim|\1|')
for name in "$@"; do
  [ -f "tests/t$name.nim" ] || { echo "no test $name; there are:" $all >&2; exit 2; }
done
[ $# -gt 0 ] || set -- $all

out=nimcache/tests
mkdir -p "$out/bin" || exit 2

run() {
  timeout 600 "$out/bin/$1" >"$out/$1.log" 2>&1
  status=$?
  last=$(tail -n 1 "$out/$1.log")
  result=FAIL
  if [ $status -eq 0 ]; then
    case $last in
      ok) result=ok ;;
      'skip: '*) result=skip ;;
    esac
  fi
  echo "$result" >"$out/$1.result"
  [ $result = ok ] && last=
  echo "$result $1${last:+: $last}"
}

for name in "$@"; do
  rm -f "$out/$name.result"
  if nimony c -d:release --nimcache:"$out/cache" -p:"$kit" -o:"$out/bin/$name" \
      "tests/t$name.nim" >"$out/$name.log" 2>&1; then
    run "$name" &
  else
    echo "FAIL $name doesn't build: $(grep -m 1 Error "$out/$name.log")"
  fi
done
wait

ok=0 skipped=0
for name in "$@"; do
  case $(cat "$out/$name.result" 2>/dev/null) in
    ok) ok=$((ok + 1)) ;;
    skip) skipped=$((skipped + 1)) ;;
  esac
done
failed=$(($# - ok - skipped))
echo "$ok ok, $skipped skipped, $failed failed"
[ $failed -eq 0 ]
