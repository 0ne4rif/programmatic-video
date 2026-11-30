# Hyperframes Rules

Tested with: Hyperframes CLI (current, per hyperframes.heygen.com/packages/cli) / FFmpeg 7.x

Hyperframes renders HTML compositions to MP4. Requires Node.js 22+ and FFmpeg.

## CLI loop
```bash
npx hyperframes init my-video     # scaffold (add --non-interactive for agents/CI)
npx hyperframes lint              # check composition structure
npx hyperframes preview           # live-reload preview in the browser
npx hyperframes render --output out/video.mp4   # final encode (user-gated)
```

Useful extras: `npx hyperframes render --quality draft` for a fast check, `npx hyperframes doctor` to diagnose the environment. If a command behaves differently from this file, run `npx hyperframes --help` and trust the CLI.

## Determinism
- Register every animation on the master GSAP / Hyperframes timeline so seeking to any timestamp renders the same frame.
- Never rely on unpaused CSS transitions, CSS `@keyframes` running on wall-clock time, `setTimeout`, or `requestAnimationFrame` loops.

## Fonts
- Wait on `document.fonts.ready` (or load fonts via `@font-face` with local files) before the timeline starts, so text never flashes a fallback font.

## Parameterization
- Keep scene copy, colors, and asset URLs in a JSON config or `data-*` attributes read by the timeline script. Do not hardcode them inside animation code.

## Safe zones and size
- Set the composition width and height from the central config; apply the safe-zone margins from `SKILL.md`.
