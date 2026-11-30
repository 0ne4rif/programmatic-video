#!/bin/sh
# Verify a rendered video against expected resolution/fps/duration/audio using ffprobe.
# Usage: verify.sh <file> [--w N] [--h N] [--fps N] [--dur SECONDS] [--tol 0.1] [--audio required|none]
set -eu

usage() {
  cat <<'EOF'
Usage: verify.sh <file> [options]

Checks a rendered video file against expected properties with ffprobe and
exits non-zero if any check fails.

Options:
  --w N              expected width in pixels
  --h N              expected height in pixels
  --fps N            expected frame rate (e.g. 30 or 29.97)
  --dur SECONDS      expected duration in seconds
  --tol SECONDS      duration tolerance in seconds (default: 0.1)
  --audio required|none   require an audio stream, or require none
  -h, --help         show this help

At least one of --w/--h/--fps/--dur/--audio must be given.
Prints PASS/FAIL per field; exits 0 only if every checked field passes.
EOF
}

FILE=""
EXP_W=""
EXP_H=""
EXP_FPS=""
EXP_DUR=""
TOL="0.1"
AUDIO_MODE=""

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --w) EXP_W="$2"; shift 2 ;;
    --h) EXP_H="$2"; shift 2 ;;
    --fps) EXP_FPS="$2"; shift 2 ;;
    --dur) EXP_DUR="$2"; shift 2 ;;
    --tol) TOL="$2"; shift 2 ;;
    --audio) AUDIO_MODE="$2"; shift 2 ;;
    --) shift; break ;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) FILE="$1"; shift ;;
  esac
done

if [ -z "$FILE" ]; then
  echo "Error: no input file given." >&2
  usage >&2
  exit 2
fi

if [ ! -f "$FILE" ]; then
  echo "Error: file not found: $FILE" >&2
  exit 2
fi

if ! command -v ffprobe >/dev/null 2>&1; then
  echo "Error: ffprobe not found on PATH." >&2
  exit 2
fi

if [ -z "$EXP_W" ] && [ -z "$EXP_H" ] && [ -z "$EXP_FPS" ] && [ -z "$EXP_DUR" ] && [ -z "$AUDIO_MODE" ]; then
  echo "Error: give at least one of --w/--h/--fps/--dur/--audio." >&2
  usage >&2
  exit 2
fi

FAIL=0

ACTUAL_W=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$FILE" 2>/dev/null || true)
ACTUAL_H=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$FILE" 2>/dev/null || true)
ACTUAL_FPS_RAW=$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$FILE" 2>/dev/null || true)
ACTUAL_DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$FILE" 2>/dev/null || true)
HAS_AUDIO=$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$FILE" 2>/dev/null || true)

# r_frame_rate is a fraction like "30/1" or "30000/1001"; convert to decimal.
to_decimal_fps() {
  awk -F/ '{ if ($2 == 0) print $1; else printf "%.4f", $1/$2 }' <<EOF
$1
EOF
}
ACTUAL_FPS=""
if [ -n "$ACTUAL_FPS_RAW" ]; then
  ACTUAL_FPS=$(to_decimal_fps "$ACTUAL_FPS_RAW")
fi

check_int() {
  name="$1"; expected="$2"; actual="$3"
  if [ -z "$expected" ]; then return 0; fi
  if [ "$expected" = "$actual" ]; then
    echo "PASS $name: $actual"
  else
    echo "FAIL $name: expected $expected, got ${actual:-<none>}"
    FAIL=1
  fi
}

check_float_tol() {
  name="$1"; expected="$2"; actual="$3"; tol="$4"
  if [ -z "$expected" ]; then return 0; fi
  if [ -z "$actual" ]; then
    echo "FAIL $name: expected $expected, got <none>"
    FAIL=1
    return 0
  fi
  ok=$(awk -v e="$expected" -v a="$actual" -v t="$tol" 'BEGIN { d = e - a; if (d < 0) d = -d; print (d <= t) ? 1 : 0 }')
  if [ "$ok" = "1" ]; then
    echo "PASS $name: $actual (expected $expected +/- $tol)"
  else
    echo "FAIL $name: expected $expected +/- $tol, got $actual"
    FAIL=1
  fi
}

check_int "width" "$EXP_W" "$ACTUAL_W"
check_int "height" "$EXP_H" "$ACTUAL_H"
check_float_tol "fps" "$EXP_FPS" "$ACTUAL_FPS" "0.05"
check_float_tol "duration" "$EXP_DUR" "$ACTUAL_DUR" "$TOL"

if [ -n "$AUDIO_MODE" ]; then
  case "$AUDIO_MODE" in
    required)
      if [ -n "$HAS_AUDIO" ]; then
        echo "PASS audio: present"
      else
        echo "FAIL audio: expected an audio stream, found none"
        FAIL=1
      fi
      ;;
    none)
      if [ -z "$HAS_AUDIO" ]; then
        echo "PASS audio: absent"
      else
        echo "FAIL audio: expected no audio stream, found one"
        FAIL=1
      fi
      ;;
    *)
      echo "Error: --audio must be 'required' or 'none', got '$AUDIO_MODE'" >&2
      exit 2
      ;;
  esac
fi

# Optional warnings: long black or silent stretches. Non-fatal.
if command -v ffmpeg >/dev/null 2>&1; then
  BLACK=$(ffmpeg -v error -i "$FILE" -vf "blackdetect=d=1:pic_th=0.98" -an -f null - 2>&1 | grep -c "black_start" || true)
  if [ "$BLACK" -gt 0 ] 2>/dev/null; then
    echo "WARN: detected $BLACK black segment(s) of 1s or longer"
  fi
  if [ -n "$HAS_AUDIO" ]; then
    SILENT=$(ffmpeg -v error -i "$FILE" -af "silencedetect=d=2:n=-30dB" -vn -f null - 2>&1 | grep -c "silence_start" || true)
    if [ "$SILENT" -gt 0 ] 2>/dev/null; then
      echo "WARN: detected $SILENT silent segment(s) of 2s or longer"
    fi
  fi
fi

if [ "$FAIL" -ne 0 ]; then
  echo "Result: FAIL"
  exit 1
fi
echo "Result: PASS"
