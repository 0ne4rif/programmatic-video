# programmatic-video

An [Agent Skill](https://agentskills.io) that teaches AI coding agents to build videos from code: motion graphics, UI demos, captions, and rendered MP4s.

It supports three engines:

| Engine | Best for |
| :--- | :--- |
| **Remotion** | React/TypeScript motion graphics and UI demos |
| **Hyperframes** | HTML/CSS/GSAP/Lottie compositions |
| **FFmpeg** | Trimming, stitching, overlays, audio muxing, caption burn-in |

## What it does

- Asks only for what's missing (format, duration, engine, audio/captions), then proposes a scene-by-scene frame budget for your approval before writing code.
- Applies sensible defaults: colors, typography, and platform safe zones for 16:9, 9:16, and 1:1.
- Enforces deterministic, frame-synced animation so renders match the preview.
- Previews first and renders the final file only when you ask.
- Produces a synchronized `.srt` whenever there is narration or dialogue.

## Install

**With the skills CLI (recommended)**

```bash
npx skills add 0ne4rif/programmatic-video
```

Useful options: `-g` installs for your user instead of the current project, and `-a claude-code` targets one agent.

**Manually**

Clone this repo, then copy `skills/programmatic-video/` into your agent's skills directory. For Claude Code:

```bash
git clone https://github.com/0ne4rif/programmatic-video.git /tmp/programmatic-video

# Personal (all projects)
cp -r /tmp/programmatic-video/skills/programmatic-video ~/.claude/skills/

# Or per project
mkdir -p .claude/skills && cp -r /tmp/programmatic-video/skills/programmatic-video .claude/skills/
```

Other agents that support the Agent Skills format use their own skills path; check your agent's documentation.

## Requirements

- Node.js (22+ for Hyperframes)
- FFmpeg
- Remotion or Hyperframes, depending on the engine you choose (the agent will scaffold the project with `npx`)

## Usage

Just describe the video you want. Examples:

- "Make a 15-second 9:16 Remotion intro for my SaaS product with a headline and a logo reveal."
- "Build a 30-second 16:9 Hyperframes product demo with captions from this voiceover script."
- "Use FFmpeg to trim this clip to 0:05–0:20, add my logo bottom-right, and mux this audio track."

## Structure

```
skills/programmatic-video/
├── SKILL.md              # Workflow, defaults, and rules
├── references/
│   ├── remotion.md       # Remotion rules, fonts, props, audio
│   ├── hyperframes.md    # Hyperframes CLI loop and timeline rules
│   ├── ffmpeg.md         # FFmpeg recipes
│   ├── captions.md       # Caption timings and .srt export
│   └── motion.md         # Motion-design defaults (timing, easing, stagger)
├── scripts/
│   ├── verify.sh         # ffprobe-based render QA (resolution/fps/duration/audio)
│   ├── contact-sheet.sh  # tile sampled frames into one PNG for visual review
│   └── srt-lint.py       # validate .srt timing/formatting
└── evals/
    └── evals.json        # sample prompts with expected-output checks
```

## Why this skill

- **Multi-engine routing:** picks Remotion, Hyperframes, or FFmpeg from signals in the request instead of asking every time.
- **Headless-safe by default:** the default workflow renders still frames and draft MP4s for self-verification; it never requires a browser or a blocking preview server to make progress.
- **FFmpeg finishing:** trimming, stitching, muxing, and caption burn-in for existing footage, not just from-scratch generation.
- **Self-verification:** `scripts/verify.sh` checks every render against the requested resolution/fps/duration/audio with `ffprobe`; `scripts/srt-lint.py` checks every caption file.

Remotion publishes its own best-practices skill focused on writing Remotion code well. This skill complements it: it covers *routing* (which engine to use), FFmpeg finishing, and headless QA across all three engines.

## Validate

```bash
uvx --from "git+https://github.com/agentskills/agentskills#subdirectory=skills-ref" skills-ref validate ./skills/programmatic-video
```

## Evals

Sample prompts and expected-output checks live in `skills/programmatic-video/evals/evals.json`. There is no bundled eval runner; check each prompt's output against its listed checks manually, or wire the file into a skill-creator eval harness if you have one.

## Contributing

Issues and pull requests are welcome. If a command in the references no longer matches the current CLI of Remotion, Hyperframes, or FFmpeg, please open an issue or a PR.

## License

[MIT](LICENSE) © 2026 0ne4rif
