# Remotion Rules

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
- Use `<Audio src={staticFile('track.mp3')} />` inside the composition; trim with `startFrom` / `endAt` and set `volume`.
- Use `<OffthreadVideo>` for embedded video, not a bare `<video>`.
- Reference assets with `staticFile()` from `public/`.

## Preview and render
- Preview: `npx remotion studio`
- Final: `npx remotion render <CompositionId> out/video.mp4 --codec=h264 --pixel-format=yuv420p`
- Single-frame check: `npx remotion still <CompositionId> out/frame.png --frame=45`
