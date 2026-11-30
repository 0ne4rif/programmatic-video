#!/bin/sh
# Build a single contact-sheet PNG by sampling frames evenly across a video,
# so an agent can review pacing/safe-zones/text without a preview server.
# Usage: contact-sheet.sh <file> [--cols 4] [--rows 3] [--out sheet.png]
set -eu

usage() {
  cat <<'EOF'
Usage: contact-sheet.sh <file> [options]

Samples COLS*ROWS frames evenly across the video's duration, tiles them
into one PNG, and prints the output path.

Options:
  --cols N      tile columns (default: 4)
  --rows N      tile rows (default: 3)
  --out PATH    output PNG path (default: <file>.contact-sheet.png)
  -h, --help    show this help
EOF
}

FILE=""
COLS=4
ROWS=3
OUT=""

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --cols) COLS="$2"; shift 2 ;;
    --rows) ROWS="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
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
if [ -z "$OUT" ]; then
  OUT="${FILE}.contact-sheet.png"
fi
if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "Error: ffmpeg not found on PATH." >&2
  exit 2
fi
if ! command -v ffprobe >/dev/null 2>&1; then
  echo "Error: ffprobe not found on PATH." >&2
  exit 2
fi

TILES=$((COLS * ROWS))
if [ "$TILES" -le 0 ]; then
  echo "Error: --cols and --rows must be positive." >&2
  exit 2
fi

DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$FILE" 2>/dev/null || true)
if [ -z "$DUR" ]; then
  echo "Error: could not read duration from $FILE" >&2
  exit 1
fi

# Sample N frames evenly spaced across the duration (fps = tiles/duration),
# scale for a readable thumbnail, then tile into one image.
FPS=$(awk -v d="$DUR" -v n="$TILES" 'BEGIN { if (d <= 0) { print 1 } else { printf "%.6f", n/d } }')

if ! ffmpeg -y -v error -i "$FILE" -vf "fps=${FPS},scale=480:-1,tile=${COLS}x${ROWS}" -frames:v 1 "$OUT"; then
  echo "Error: ffmpeg failed to build contact sheet." >&2
  exit 1
fi

if [ ! -s "$OUT" ]; then
  echo "Error: no output produced at $OUT" >&2
  exit 1
fi

echo "$OUT"
