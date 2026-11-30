---
name: programmatic-video
description: Build code-driven videos with Remotion (React/TypeScript), Hyperframes (HTML/CSS/GSAP), or FFmpeg (trim, stitch, overlay, audio mux). Use for Reels, TikToks, YouTube Shorts, explainer videos, animated intros, logo reveals, product demo videos, motion graphics, UI demos, burned-in or soft subtitles/captions, and rendering MP4s or GIFs from code — including when the user doesn't name an engine. Not for manual editing in Premiere/CapCut/DaVinci or other GUI video editors.
compatibility: "Requires Node.js (22+ for Hyperframes) and/or FFmpeg installed in the local shell environment. Safe for headless/unattended agents: the default workflow never requires a browser or a long-running server."
license: MIT
metadata:
  author: 0ne4rif
  version: "1.4"
---

# Programmatic Video Builder

Detailed engine rules live in `references/`. Read only the file for the engine in use:

- `references/remotion.md`: Remotion project rules, fonts, audio, props
- `references/hyperframes.md`: Hyperframes CLI loop and timeline rules
- `references/ffmpeg.md`: FFmpeg recipes (trim, concat, overlay, mux, captions, preview)
- `references/captions.md`: producing and exporting `.srt` files
- `references/motion.md`: motion-design defaults (timing, easing, stagger) — read before writing the blueprint

`scripts/` holds headless QA helpers (see section 6). `evals/evals.json` has sample prompts to sanity-check this skill after an edit.

## 1. Pre-Flight Intake

Ask only for parameters the brief doesn't already cover, in one concise message:

1. **Format & Resolution:** `16:9` (`1920x1080`), `9:16` (`1080x1920`), `1:1` (`1080x1080`), or `4:5` (`1080x1350`). Default `30fps` (`60fps` for UI screen captures).
2. **Duration:** Target runtime in seconds (`durationInFrames = seconds * fps`). Skip this if a voiceover file sets it (section 2).

**Engine** is inferred, not asked, unless the signals conflict or are absent:

| Signal | Engine |
| :--- | :--- |
| Existing footage to trim/stitch/overlay/mux/reformat | FFmpeg |
| Existing React/TS project, data-driven/templated variations, many renders from props | Remotion |
| HTML/CSS/GSAP/Lottie assets, designer-authored web animations | Hyperframes |
| Motion graphics from scratch, no strong signal | Remotion (default) |
| Mixed (generate + finish) | Generate in Remotion/Hyperframes, finish in FFmpeg |

If Remotion is chosen for a company/commercial project, mention once: Remotion is free for individuals and small companies, but larger companies need a paid license (remotion.dev/license). Don't block on it.

## 2. Scene Blueprint

If a voiceover file exists, read its length first (`ffprobe -v error -show_entries format=duration -of csv=p=0 vo.mp3`) — it sets the duration, not a guess.

Before creating files, output a compact frame-budget table. The motion column must name the concrete motion (timing, direction, easing) from `references/motion.md`, not a generic label:

| Scene | Frame Range (Seconds) | Visual Action & Motion | On-Screen Text / Audio |
| :--- | :--- | :--- | :--- |
| 1 | `0–90` (`0.0–3.0s`) | Headline slides up 40px, 12f ease-out; logo scales 0.9→1, spring (damping 200) | Headline + SFX |

Wait for the user to confirm the blueprint before scaffolding. **Skip the wait** if the user said to go ahead without approval (for example "just build it"); state the blueprint and continue.

## 3. Styling & Platform Safe Zones

Apply these defaults unless the user gives brand rules:

- **Color Palette:**
  - Canvas: `#0A0A0A` (dark) or `#FAFAFA` (light)
  - Primary text: `#FAFAFA` on dark, `#111111` on light
  - Muted / secondary: `#71717A`
  - Accent: `#3B82F6`
- **Typography:** `Inter` (500, 700) for UI and headlines; `JetBrains Mono` (400) for code and technical callouts.
- **Safe-Zone Margins:**
  - `16:9`: minimum `80px` on all sides.
  - `9:16`: keep captions and key visuals inside `180px` top, `380px` bottom (platform UI), `140px` right (engagement icons), `60px` left.
  - `1:1`: minimum `80px` on all sides; add extra bottom margin (`120px`) when the destination is a feed (overlaid UI).
  - `4:5` (`1080x1350`, common for Instagram feed): same as `1:1` — `80px` sides/top, `120px` bottom.

## 4. Implementation Rules (all engines)

- **Centralize timing constants:** keep `FPS`, `WIDTH`, `HEIGHT`, and `DURATION_IN_FRAMES` in one config file. Never hardcode magic frame numbers inside scenes.
- **Parameterize content:** expose copy, colors, and media paths through typed props (Remotion) or a JSON config / `data-*` attributes (Hyperframes), so variations render without code edits.
- **Deterministic motion only:** every frame must be a pure function of time. Engine-specific rules are in the reference files.
- **Load fonts before rendering any frame:** the method differs per engine (see the reference files).

## 5. Build Loop (default: self-verify, no blocking server)

After the blueprint is confirmed (or skipped), render a **fast draft automatically** — don't wait for an explicit "render" request:

- Remotion: `npx remotion render <CompositionId> out/draft.mp4 --scale=0.5`
- Hyperframes: `npx hyperframes render --output out/draft.mp4 --quality draft`
- FFmpeg: use the low-res preview recipe in `references/ffmpeg.md` (keep audio — pacing can't be judged silently)

Then self-verify instead of opening a preview server:

1. Render a still at each scene's midpoint (Remotion: `npx remotion still <CompositionId> out/frames/scene-N.png --frame=<mid>`; Hyperframes: `npx hyperframes snapshot --frames N` or `--review` for a beat sheet, see `references/hyperframes.md`; FFmpeg projects: extract directly from the draft with `ffmpeg -ss <t> -frames:v 1`).
2. Build one contact sheet: `scripts/contact-sheet.sh out/draft.mp4`.
3. Check each frame for: text overflow/clipping, safe-zone violations, fallback fonts (text rendered in a system font instead of the loaded one), empty/black frames, low contrast.
4. Fix issues, re-render the draft, repeat until the contact sheet is clean.
5. Run `scripts/verify.sh out/draft.mp4 --w <W> --h <H> --fps <FPS> --dur <SECONDS> --audio <required|none>`. Fix anything it reports FAIL on.

Render the **final full-quality file** once the draft passes QA — on user request, or automatically if the brief already asked for a final deliverable. Run `scripts/verify.sh` again on the final file.

A preview server (`npx remotion studio`, `npx hyperframes preview`) is **optional**, for a human watching interactively. If started, run it in the background and never await it — it must not block the build loop.

**Captions:** whenever narration or dialogue is included, output a synchronized `.srt` (see `references/captions.md`) and lint it: `scripts/srt-lint.py captions.srt`.
