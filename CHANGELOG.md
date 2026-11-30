# Changelog

All notable changes to this skill are documented here. Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [1.4] - 2026-11-30

### Fixed
- README install/validate paths now match the real skill location (`skills/programmatic-video/`); manual install previously copied nothing (T1).
- Stale Remotion APIs in `references/remotion.md`: `startFrom`/`endAt` replaced with `trimBefore`/`durationInFrames` on `@remotion/media`'s `<Audio>`/`<Video>`; `<Artifact>`/`serializeSrt` usage in `references/captions.md` checked against current docs (T2).
- `references/hyperframes.md` CLI commands corrected and expanded against the current Hyperframes CLI (`snapshot`, `check`, `lint`, `transcribe`, `render` flags) — several commands in the previous version no longer matched the real CLI (T10).
- FFmpeg `amix` recipes now pass `normalize=0` so adding inputs no longer silently halves existing volumes; added a real `sidechaincompress` ducking recipe, a 3-input (video + separate voiceover + music) mux recipe, explicit `-map 0 -map 1` on the soft-subtitle recipe, and a real multi-clip `concat` filter that normalizes scale/fps/SAR/sample rate (T9).

### Added
- `references/motion.md`: concrete motion-design defaults (entrance/exit/stagger timing, easing, text hold time, transitions) so blueprint motion columns name real numbers instead of generic labels (T6).
- `scripts/verify.sh`, `scripts/contact-sheet.sh`, `scripts/srt-lint.py`: headless QA helpers for every render and caption file (T7).
- `evals/evals.json`: sample prompts with expected-output checks for regression-checking this skill after an edit (T15).
- 1:1 and 4:5 safe-zone margins (T11).
- `Tested with:` version line at the top of every reference file.

### Changed
- Default workflow is now headless-safe: renders a fast draft automatically, self-verifies with rendered stills + a contact sheet + `scripts/verify.sh` instead of requiring a preview server, and only treats a preview server as optional for an interactive human reviewer (T3, T4).
- Engine choice is now inferred from signals in the request (existing footage → FFmpeg, existing React/TS project → Remotion, HTML/CSS/GSAP assets → Hyperframes) instead of always asking (T5).
- A voiceover file's length now sets composition duration automatically instead of being guessed (T8).
- Skill `description` frontmatter expanded with the trigger phrases people actually use (Reels, TikTok, Shorts, explainer, logo reveal, captions, etc.) and a specific negative boundary (T12).
- README explains why this skill exists relative to Remotion's own best-practices skill, and documents `scripts/` and `evals/` (T13).

## [1.3] and earlier

Not tracked in this changelog; see git history.
