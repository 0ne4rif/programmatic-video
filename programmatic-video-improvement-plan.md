# Handover Plan: Improve `programmatic-video` Agent Skill

**Repo:** https://github.com/0ne4rif/programmatic-video
**Owner:** 0ne4rif
**Goal:** Fix broken install paths and stale APIs, make the skill work for headless agents (self-verification instead of blocking preview servers), and raise output quality with motion-design guidance, helper scripts, and evals.

---

## 0. Ground rules for the implementing agent

- Work on a branch: `git checkout -b improve/v1.4`. One commit per task (use the task ID in the message, e.g. `T1: fix README install paths`). Do not push to `main`.
- **Verify every API claim against current docs before writing it.** Remotion, Hyperframes, and FFmpeg CLIs change. If something in this plan contradicts the live docs or `--help` output, trust the docs and note the discrepancy in the PR description.
- Keep `SKILL.md` lean (target under 120 lines). Detail belongs in `references/`. Progressive disclosure is a design goal of this skill: the agent should only read the reference for the engine in use.
- Don't change the default palette, typography, or safe-zone numbers unless a task says to.
- Assumed audience: **both** local Claude Code users and unattended/sandboxed agents. Defaults must be safe headless (no step may require a browser or a long-running server to make progress).

### Target structure after this plan

```
programmatic-video/            # repo root (decide in T1 whether skill lives here or in skills/)
├── SKILL.md
├── README.md
├── CHANGELOG.md
├── LICENSE
├── references/
│   ├── remotion.md
│   ├── hyperframes.md
│   ├── ffmpeg.md
│   ├── captions.md
│   └── motion.md              # new
├── scripts/                   # new
│   ├── verify.sh
│   ├── contact-sheet.sh
│   └── srt-lint.py
└── evals/                     # new
    └── evals.json
```

---

## Phase 1: Fix what is broken (do first)

### T1. Fix README install/validate paths
**Problem:** README says to copy `skills/programmatic-video/` and validates `./skills/programmatic-video`, but `SKILL.md` is at the repo root. Manual install copies nothing.

**Do:**
- Pick ONE layout. Recommended: move skill files into `skills/programmatic-video/` (matches the `npx skills add` convention and leaves room for future skills). Alternative: keep at root and fix README.
- Update the README "Install", "Structure", and "Validate" sections so every path matches reality.
- Confirm `npx skills add 0ne4rif/programmatic-video` resolves with the chosen layout (check the skills CLI docs for how it discovers `SKILL.md`).

**Acceptance:**
- [ ] Every path in README exists in the repo.
- [ ] `skills-ref validate <path>` passes on the documented path.

### T2. Update stale Remotion APIs
**Problem:** `references/remotion.md` uses `startFrom` / `endAt` on `<Audio>` (deprecated; renamed `trimBefore` / `trimAfter` in v4.0.319). Remotion now recommends `<Audio>` / `<Video>` from `@remotion/media`.

**Do:**
- Replace `startFrom` / `endAt` with `trimBefore` plus `durationInFrames` (check docs: `trimAfter` may itself be deprecated in favour of `durationInFrames` on `@remotion/media` components).
- Show the `@remotion/media` import and install command (`npx remotion add @remotion/media`).
- Re-check `<OffthreadVideo>` guidance against current docs; update if `@remotion/media` `<Video>` is now preferred.
- Re-check `<Artifact>` and `serializeSrt` usage in `captions.md`.
- Add a line at the top of each reference: `Tested with: Remotion 4.0.x / Hyperframes x.y / FFmpeg 7.x` (fill in real versions you verified).

**Acceptance:**
- [ ] No deprecated props remain in any reference.
- [ ] Each reference has a "Tested with" line.

---

## Phase 2: Headless-safe workflow (biggest quality lever)

### T3. Add self-verification by rendering key frames
**Problem:** The preview step relies on `npx remotion studio` / `npx hyperframes preview`, which are long-running servers. Headless agents hang on them or can't see the result.

**Do:**
- In `SKILL.md` section 5, make the default loop: **render stills at the midpoint of each scene, build a contact sheet, view it, fix issues, repeat.**
  - Remotion: `npx remotion still <CompositionId> out/frames/scene-N.png --frame=<mid>`
  - Hyperframes: check the CLI for a still/frame command; otherwise render a draft and extract frames with FFmpeg.
  - Any engine: `scripts/contact-sheet.sh out/draft.mp4` (see T7).
- List what the agent must check in each frame: text overflow/clipping, safe-zone violations, fallback fonts, empty/black frames, contrast.
- Keep preview servers as an **optional** step "when a human is watching interactively", run in the background and never awaited.

**Acceptance:**
- [ ] The default path in `SKILL.md` never requires a browser or a blocking process.
- [ ] A frame-QA checklist exists in `SKILL.md`.

### T4. Replace "render only on explicit request" with draft-by-default
**Do:**
- After blueprint approval (or "just build it"), render a **fast draft** automatically:
  - Remotion: `--scale=0.5` (or lower `--crf`/faster settings; verify flags)
  - Hyperframes: `--quality draft`
  - FFmpeg: low-res preview recipe (keep audio, see T9)
- Final full-quality render: on user request, or automatically if the user explicitly asked for a final file in the brief.
- Run `scripts/verify.sh` after every render.

**Acceptance:**
- [ ] "Make me a video" ends with a viewable MP4 delivered, not just a running preview.

### T5. Agent picks the engine (routing rules)
**Do:**
- In Pre-Flight Intake, change "Engine" from a question into a decision with rules. Ask only if ambiguous:
  | Signal | Engine |
  | :--- | :--- |
  | Existing footage to trim/stitch/overlay/mux/reformat | FFmpeg |
  | Existing React/TS project, data-driven or templated variations, many renders from props | Remotion |
  | HTML/CSS/GSAP/Lottie assets, designer-authored web animations | Hyperframes |
  | Motion graphics from scratch, no strong signal | Remotion (default) |
  | Mixed (generate + finish) | Generate in Remotion/Hyperframes, finish in FFmpeg |
- Add a one-line licensing note: Remotion is free for individuals and small companies, but larger companies need a company license; link to remotion.dev/license. Mention it once when Remotion is chosen for a company/commercial project, without blocking.

**Acceptance:**
- [ ] Intake asks at most the missing non-engine parameters when the engine is inferable.
- [ ] License note present and linked.

---

## Phase 3: Output quality

### T6. New `references/motion.md` (about 40–60 lines)
**Problem:** The blueprint only says things like "Hook animation", which leaves every motion decision to the model and gives generic results.

**Include (concrete numbers, all at 30fps, scale for 60fps):**
- Entrance/exit durations: about 8–15 frames; scene transitions about 10–20 frames.
- Easing defaults: ease-out for entrances, ease-in for exits; Remotion `spring()` starting config (e.g. `damping: 200` for no bounce); GSAP equivalents (`power2.out`, `power2.in`).
- Stagger: 3–5 frames between list items/words.
- On-screen text hold time: about 2.5–3 words/second plus a 0.5s buffer; never under 1s.
- One focal point per scene; hook within the first 1–2s for 9:16 social.
- Transition options: Remotion `@remotion/transitions` (`TransitionSeries`); GSAP timeline crossfades.
- Blueprint "Visual Action & Motion" column must name the motion (e.g. "headline slides up 40px, 12f ease-out; logo scales 0.9→1, spring"), not just "animation".

Link it from `SKILL.md` section 2 (blueprint) and add it to the references list.

**Acceptance:**
- [ ] `motion.md` exists with numeric defaults.
- [ ] Blueprint instructions require concrete motion descriptions.

### T7. Add `scripts/`
All scripts: POSIX shell or Python 3 stdlib only, `--help` output, non-zero exit on failure, referenced from `SKILL.md`.

- **`verify.sh <file> [--w N] [--h N] [--fps N] [--dur SECONDS] [--tol 0.1] [--audio required|none]`**
  - Uses `ffprobe` to read width, height, r_frame_rate, duration, audio stream presence.
  - Compares to expected values and prints PASS/FAIL per field; exits 1 on any FAIL.
  - Optional: run `blackdetect` and `silencedetect` and warn on long black/silent stretches.
- **`contact-sheet.sh <file> [--cols 4] [--rows 3] [--out sheet.png]`**
  - Samples frames evenly across the duration, tiles them (`fps=…,scale=480:-1,tile=CxR`), writes one PNG, prints the path.
- **`srt-lint.py <file.srt> [--max-chars 42] [--min 1.0] [--max 6.0]`**
  - Checks sequential numbering, `HH:MM:SS,mmm` with comma, start < end, no overlaps, cue duration bounds, max 2 lines, max chars per line.

**Acceptance:**
- [ ] Each script runs on a sample file and returns correct exit codes (test with one passing and one failing input).
- [ ] `SKILL.md` tells the agent to run `verify.sh` after every render and `srt-lint.py` on every `.srt`.

### T8. Voiceover-driven duration
**Do:**
- In `SKILL.md` intake/blueprint: if a voiceover file exists, **its length sets the duration**. Read it first with `ffprobe -v error -show_entries format=duration -of csv=p=0 vo.mp3`, then build the frame budget.
- In `remotion.md`: show `calculateMetadata` setting `durationInFrames` from the audio duration (verify the current API and helper for reading media duration).
- In `hyperframes.md`: equivalent approach (read duration, set composition length from config).

**Acceptance:**
- [ ] With a voiceover, the rendered duration matches the audio within ±1 frame (check with `verify.sh`).

---

## Phase 4: Reference correctness and completeness

### T9. Fix FFmpeg recipes (`references/ffmpeg.md`)
- **amix:** add `normalize=0` (check minimum FFmpeg version) so volumes aren't silently divided. Add a proper ducking recipe with `sidechaincompress`.
- **Separate voiceover file:** add a recipe for video (with or without its own audio) + separate VO file + background music (3 inputs).
- **Burned-in captions safe zone:** add `subtitles=captions.srt:force_style='FontName=Inter,FontSize=…,MarginV=…'`. Note that libass margins are measured in the subtitle script resolution (default PlayResY 288), not video pixels; give a worked conversion for 1080x1920 so the caption sits above the bottom 380px. Test it by rendering and checking with the contact sheet.
- **Soft subtitles:** add explicit `-map 0 -map 1`.
- **Low-res preview:** keep audio (remove `-an`; use `-c:a aac -b:a 96k`), since pacing can't be judged silently.
- **Concat with mismatched clips:** add a real `concat` filter example that normalizes scale, fps, SAR, and audio sample rate.
- Keep `-preset veryfast` default (already present).

**Acceptance:**
- [ ] Every recipe executed once against generated test media (`ffmpeg -f lavfi -i testsrc2…` / `sine=…`) without errors.

### T10. Flesh out `references/hyperframes.md`
- Add one **minimal working composition** (HTML + timeline script) showing: composition size from config, a registered GSAP timeline, font loading, and data attributes/JSON config for copy.
- Verify every CLI command against `npx hyperframes --help` and the official docs/repo; fix any drift.
- Add the transcribe command usage for captions if still current.

**Acceptance:**
- [ ] The example passes `npx hyperframes lint` and renders a draft.

### T11. Safe zones for 1:1 (and 4:5)
- In `SKILL.md` section 3, add `1:1` safe zone (e.g. minimum 80px all sides, extra bottom margin for feed UI) and consider adding `4:5` (`1080x1350`) since it's common for Instagram feed. Research current platform guidance before setting numbers; state the source in a comment or the PR.

---

## Phase 5: Discoverability, versioning, evals

### T12. Improve the `description` frontmatter
- Keep it under 1024 characters. Add trigger phrases people actually use: "Reels", "TikTok", "YouTube Shorts", "explainer video", "animated intro", "logo reveal", "subtitles/captions", "MP4", "GIF", "product demo video".
- State that it applies even when the user doesn't name an engine.
- Keep the negative boundary (not for GUI editing) but make it specific: e.g. "Not for manual editing in Premiere/CapCut/DaVinci."

### T13. README positioning
- Add a short "Why this skill" section: multi-engine routing, FFmpeg finishing, self-verification (frames + `verify.sh`), and captions. Note that Remotion publishes its own best-practices skill and that this one complements it by covering routing, FFmpeg, and QA.
- Document `scripts/` and `evals/`.

### T14. Versioning
- Bump frontmatter `metadata.version` to `"1.4"`.
- Add `CHANGELOG.md` (Keep a Changelog format) with entries for 1.4 summarizing T1–T13.
- After merge, tag `v1.4.0` (leave the tag for the owner if you lack push rights).

### T15. Evals (`evals/evals.json`)
Create 6–8 test prompts with expected checks, compatible with the skill-creator eval format if available:
1. "15s 9:16 Remotion SaaS intro with headline + logo reveal" → 1080x1920, 30fps, 15s, frames pass safe-zone check.
2. "Trim clip.mp4 to 0:05–0:20, add logo bottom-right, mux music.mp3" → FFmpeg chosen without asking, 15s output, audio present.
3. "30s 16:9 explainer from this voiceover (vo.mp3) with captions" → duration = VO length, valid `.srt` passes `srt-lint.py`.
4. "Make an animated intro" (no engine, no format) → asks only for missing format/duration, picks engine itself.
5. "Just build it: 10s 1:1 product teaser" → no approval wait, draft MP4 delivered.
6. "Convert this landscape video to vertical with burned-in captions" → captions above bottom 380px (contact-sheet check).
7. Hyperframes: "Turn this GSAP HTML animation into an MP4" → Hyperframes chosen, lint passes.
8. Headless check: any of the above must complete without launching a blocking preview server.

**Acceptance:**
- [ ] `evals/evals.json` exists; README explains how to run it.
- [ ] Run at least evals 1, 2, 4, 5 with and without the updated skill and record results in the PR description.

---

## Execution order and estimate

| Order | Tasks | Est. effort | Why first |
| :--- | :--- | :--- | :--- |
| 1 | T1, T2 | 1–2 h | Broken today; users hit these immediately |
| 2 | T3, T4, T5, T7 | 4–6 h | Biggest output-quality and usability gains; T7 scripts are used by T3/T4 |
| 3 | T6, T8 | 2–3 h | Quality of the videos themselves |
| 4 | T9, T10, T11 | 3–5 h | Correctness of references |
| 5 | T12–T15 | 2–3 h | Discoverability, release hygiene, proof it works |

## Definition of done
- [ ] All acceptance boxes checked.
- [ ] `skills-ref validate` passes.
- [ ] `SKILL.md` under ~120 lines; references link correctly.
- [ ] PR opened against `main` with: summary per task, any doc discrepancies found, eval results before/after.
- [ ] No step in the default workflow requires a browser or blocking process.
