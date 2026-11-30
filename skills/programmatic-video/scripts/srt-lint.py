#!/usr/bin/env python3
"""Lint an .srt file for numbering, timestamp format, overlaps, and cue bounds."""
import argparse
import re
import sys

TIMESTAMP_RE = re.compile(r"^(\d{2}):(\d{2}):(\d{2}),(\d{3})$")
ARROW_RE = re.compile(r"^(\S+)\s+-->\s+(\S+)$")


def parse_timestamp(raw):
    m = TIMESTAMP_RE.match(raw)
    if not m:
        return None
    h, mi, s, ms = (int(x) for x in m.groups())
    return ((h * 60 + mi) * 60 + s) * 1000 + ms


def parse_cues(text):
    """Split into cues; returns (cues, parse_errors). A cue is a dict."""
    blocks = re.split(r"\r?\n\r?\n+", text.strip())
    cues = []
    errors = []
    for block in blocks:
        if not block.strip():
            continue
        lines = block.splitlines()
        if len(lines) < 2:
            errors.append(f"Malformed cue block (too few lines): {block!r}")
            continue
        index_line = lines[0].strip()
        time_line = lines[1].strip()
        text_lines = [l for l in lines[2:] if l.strip() != ""]

        try:
            index = int(index_line)
        except ValueError:
            errors.append(f"Cue index is not an integer: {index_line!r}")
            index = None

        m = ARROW_RE.match(time_line)
        if not m:
            errors.append(f"Cue {index_line}: bad timestamp line: {time_line!r}")
            start_raw, end_raw = None, None
        else:
            start_raw, end_raw = m.group(1), m.group(2)

        start_ms = parse_timestamp(start_raw) if start_raw else None
        end_ms = parse_timestamp(end_raw) if end_raw else None
        if start_raw and start_ms is None:
            errors.append(f"Cue {index_line}: start timestamp not HH:MM:SS,mmm: {start_raw!r}")
        if end_raw and end_ms is None:
            errors.append(f"Cue {index_line}: end timestamp not HH:MM:SS,mmm: {end_raw!r}")

        cues.append({
            "index": index,
            "start_ms": start_ms,
            "end_ms": end_ms,
            "lines": text_lines,
            "raw_index": index_line,
        })
    return cues, errors


def lint(text, max_chars, min_dur, max_dur):
    cues, errors = parse_cues(text)
    warnings = []

    expected = 1
    for cue in cues:
        if cue["index"] is not None and cue["index"] != expected:
            errors.append(f"Cue numbering out of sequence: expected {expected}, got {cue['index']}")
        expected += 1

        if cue["start_ms"] is not None and cue["end_ms"] is not None:
            if cue["start_ms"] >= cue["end_ms"]:
                errors.append(f"Cue {cue['raw_index']}: start >= end ({cue['start_ms']}ms >= {cue['end_ms']}ms)")
            else:
                dur = (cue["end_ms"] - cue["start_ms"]) / 1000.0
                if dur < min_dur:
                    warnings.append(f"Cue {cue['raw_index']}: duration {dur:.2f}s below minimum {min_dur}s")
                if dur > max_dur:
                    warnings.append(f"Cue {cue['raw_index']}: duration {dur:.2f}s above maximum {max_dur}s")

        if len(cue["lines"]) > 2:
            errors.append(f"Cue {cue['raw_index']}: {len(cue['lines'])} text lines (max 2)")
        for line in cue["lines"]:
            if len(line) > max_chars:
                errors.append(f"Cue {cue['raw_index']}: line exceeds {max_chars} chars ({len(line)}): {line!r}")

    # Overlap check: cues with usable timestamps, in file order.
    timed = [c for c in cues if c["start_ms"] is not None and c["end_ms"] is not None]
    for prev, cur in zip(timed, timed[1:]):
        if cur["start_ms"] < prev["end_ms"]:
            errors.append(
                f"Overlap: cue {prev['raw_index']} ends at {prev['end_ms']}ms, "
                f"cue {cur['raw_index']} starts at {cur['start_ms']}ms"
            )

    return errors, warnings


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", help="path to the .srt file")
    parser.add_argument("--max-chars", type=int, default=42, help="max characters per line (default: 42)")
    parser.add_argument("--min", type=float, default=1.0, dest="min_dur", help="min cue duration in seconds (default: 1.0)")
    parser.add_argument("--max", type=float, default=6.0, dest="max_dur", help="max cue duration in seconds (default: 6.0)")
    args = parser.parse_args()

    try:
        with open(args.file, "r", encoding="utf-8") as f:
            text = f.read()
    except OSError as e:
        print(f"Error: cannot read {args.file}: {e}", file=sys.stderr)
        sys.exit(2)

    if not text.strip():
        print(f"Error: {args.file} is empty", file=sys.stderr)
        sys.exit(2)

    errors, warnings = lint(text, args.max_chars, args.min_dur, args.max_dur)

    for w in warnings:
        print(f"WARN {w}")
    for e in errors:
        print(f"FAIL {e}")

    if errors:
        print(f"Result: FAIL ({len(errors)} error(s), {len(warnings)} warning(s))")
        sys.exit(1)

    print(f"Result: PASS (0 errors, {len(warnings)} warning(s))")
    sys.exit(0)


if __name__ == "__main__":
    main()
