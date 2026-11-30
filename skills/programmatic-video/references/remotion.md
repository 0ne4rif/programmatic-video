# Remotion Rules

Tested with: Remotion 4.0.x (4.0.319+) / FFmpeg 7.x

## Timing and motion
- Drive all motion with `useCurrentFrame()`, `interpolate()`, and `spring()`.
- Never use CSS `@keyframes`, CSS `transition`, `setTimeout`, or `requestAnimationFrame`. They are not frame-synced and render incorrectly.
- Use `<Sequence from={...} durationInFrames={...}>` to place scenes; keep the numbers in the central constants file.

## Fonts
Wait for fonts before frames render. Do not rely on `document.fonts.ready` alone.

- **Google Fonts:** use `@remotion/google-fonts`. Its `loadFont()` already holds the render until the font is ready. Load only the weights and subsets you need, because loading everything can cause render timeouts.

```tsx
import {loadFont as loadInter} from '@remotion/google-fonts/Inter';
import {loadFont as loadMono} from '@remotion/google-fonts/JetBrainsMono';

export const {fontFamily: INTER} = loadInter('normal', {
  weights: ['500', '700'],
  subsets: ['latin'],
});
export const {fontFamily: MONO} = loadMono('normal', {
  weights: ['400'],
  subsets: ['latin'],
});
```

- **Local fonts:** put the file in `public/` and use `loadFont` from `@remotion/fonts` with `staticFile()`. Or use the `FontFace` API wrapped in `delayRender()` / `continueRender()`.

## Props and variations
- Define a Zod schema for the composition props (text, theme colors, media paths) and pass it as `schema` on `<Composition>`.
- Render variations with `--props='{"title":"Hello"}'` or `--props=./props.json`.

## Audio and media
- Install the newer media package once per project: `npx remotion add @remotion/media`.
- Import `<Audio>` and `<Video>` from `@remotion/media`, not from `remotion`. The old `<Audio>`/`<Video>` (now internally `Html5Audio`/`Html5Video`) still work but are the legacy implementation.
- `startFrom`/`endAt` are deprecated; use `trimBefore` (frames to cut from the start) instead. For the end of the clip, prefer setting `durationInFrames` on the `<Sequence>`/component over `trimAfter` — some current docs list `trimAfter` itself as deprecated on `@remotion/media` components. If `durationInFrames` doesn't give the trim you need, check the installed version's docs before falling back to `trimAfter`.
- Set `volume` as a prop (0–1) or a function of frame for fades.

```tsx
import {Audio} from '@remotion/media';
import {staticFile} from 'remotion';

<Audio src={staticFile('track.mp3')} trimBefore={30} durationInFrames={300} volume={0.8} />
```

- Use `<Video>` from `@remotion/media` for embedded video (it supersedes `<OffthreadVideo>` for new projects); fall back to `<OffthreadVideo>` from `remotion` only if `@remotion/media` isn't installed.
- Reference assets with `staticFile()` from `public/`.

## Duration from a voiceover
When a voiceover file sets the composition length, measure it in `calculateMetadata` rather than hardcoding frames:

```tsx
import {getAudioDurationInSeconds} from '@remotion/media-utils';

export const calculateMetadata: CalculateMetadataFunction<Props> = async ({props}) => {
  const seconds = await getAudioDurationInSeconds(staticFile(props.voiceoverPath));
  return {durationInFrames: Math.ceil(seconds * FPS)};
};
```

`getAudioDurationInSeconds` is deprecated in newer Remotion in favor of `getMediaMetadata()` (from `@remotion/media-utils`) or Mediabunny's `computeDuration()`; check which is available in the installed version and prefer the non-deprecated one.

## Preview and render
- Preview: `npx remotion studio`
- Final: `npx remotion render <CompositionId> out/video.mp4 --codec=h264 --pixel-format=yuv420p`
- Draft (fast, for self-verification): `npx remotion render <CompositionId> out/draft.mp4 --scale=0.5`
- Single-frame check: `npx remotion still <CompositionId> out/frame.png --frame=45`
