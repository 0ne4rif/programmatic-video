# Captions and `.srt` Export

Tested with: Remotion 4.0.x / Hyperframes (CLI docs, see hyperframes.md) / FFmpeg 7.x

Always deliver a synchronized `.srt` when the video has narration or dialogue.

## Getting timings
Pick the first source that applies:
1. **User supplies an `.srt`:** use it as is. In Remotion, parse it with `parseSrt({input})` from `@remotion/captions`.
2. **Voiceover audio exists:** transcribe to word or line timings. Remotion offers `@remotion/install-whisper-cpp`, `@remotion/openai-whisper`, and `@remotion/elevenlabs`, all producing the `Caption` format. Hyperframes: `npx hyperframes transcribe <file> --model small.en` (always pass `--model` explicitly — the default silently translates non-English audio to English; use `--model small --language <code>` for known non-English, plain `--model small` to auto-detect).
3. **Script only, no audio:** estimate timings from the scene blueprint (one caption per scene or sentence) and tell the user they are estimates.

## Caption format (Remotion)
```ts
type Caption = {text: string; startMs: number; endMs: number; timestampMs: number | null; confidence: number | null};
```

## Writing the `.srt` in Remotion
Install with `npx remotion add @remotion/captions`. Use `serializeSrt()` and the `<Artifact>` component to emit the file during a render:

```tsx
import {Artifact, useCurrentFrame} from 'remotion';
import {serializeSrt, type Caption} from '@remotion/captions';

export const SrtExport: React.FC<{captions: Caption[]}> = ({captions}) => {
  const frame = useCurrentFrame();
  if (frame !== 0) return null;
  const content = serializeSrt({lines: captions.map((c) => [c])});
  return <Artifact filename="captions.srt" content={content} />;
};
```

For word-by-word captions, group words into lines first with `createTikTokStyleCaptions()` and convert each page back to `Caption[]` before serializing. The artifact lands at `out/[composition-id]/captions.srt` after rendering (not next to the video unless you move it). If the `<Artifact>` API differs in the installed version, check the Remotion docs ("Exporting subtitles"); note that artifact emission is not supported by `@remotion/cloudrun`.

## Writing the `.srt` without Remotion
Format each cue as:
```
1
00:00:00,000 --> 00:00:02,500
Caption text, max ~42 characters per line, 2 lines per cue
```
Timestamps use a comma before milliseconds. Keep cues between 1 and 6 seconds.

## Safe zones
Burned-in captions must stay inside the safe-zone margins from `SKILL.md`. For `9:16`, that means above the bottom `380px`. If burning with FFmpeg, see `references/ffmpeg.md` for the `MarginV` conversion — it's build-dependent and must be checked with a contact sheet, not assumed.
