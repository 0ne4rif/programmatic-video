# Hyperframes Rules

Tested with: Hyperframes CLI (current, per the locally installed `hyperframes-cli`/`hyperframes` skill docs — verify against `npx hyperframes <command> --help` if drift is suspected) / FFmpeg 7.x

Hyperframes renders HTML compositions to MP4. Requires Node.js 22+ and FFmpeg.

## CLI loop
```bash
npx hyperframes init my-video --skip-skills       # scaffold (non-interactive outside a TTY already)
npx hyperframes lint                              # fast static check while writing
npx hyperframes check --json                      # required gate: lint + runtime + layout + motion + contrast
npx hyperframes snapshot --frames 8                # still PNGs for self-verification (no preview server needed)
npx hyperframes preview --background                # optional: live-reload Studio for a human reviewer
npx hyperframes render --quality draft -o out/draft.mp4   # fast draft
npx hyperframes render --quality delivery -o out/video.mp4  # final encode (user-gated)
```

`validate`, `inspect`, and `layout` are deprecated aliases of `check` — don't use them. There is no separate `captions` command: run `npx hyperframes transcribe <file>` and see `references/captions.md`.

## Self-verification without a preview server
`npx hyperframes snapshot --frames N` (or `--review` for a beat sheet: start/middle of every scene plus cut seams) writes PNGs under `.hyperframes/artifacts/snapshots/` — use this for the frame-QA loop in `SKILL.md` section 5 instead of opening `preview`. `check --snapshots` writes the same kind of evidence alongside its audit findings.

## Determinism
- Register every animation on the master GSAP timeline, keyed by composition id: `window.__timelines["intro"] = gsap.timeline({paused: true})`. Only the root timeline is paused by the runtime — never call `tl.play()` yourself.
- Use `fromTo(...)`, not `from(...)`, for every tween: the runtime re-seeks a scene each time it's shown, and `from` only records its start state once, so it drifts on seek-back.
- Never rely on unpaused CSS transitions, CSS `@keyframes` running on wall-clock time, `setTimeout`, or `requestAnimationFrame` loops.

## Fonts
- Common families (Inter, Montserrat, Outfit, Nunito, Oswald, Space Mono, JetBrains Mono, Roboto, and others) are bundled and resolve by name with no setup.
- Any other family needs `@font-face` with a real file in the project (`src: url('assets/fonts/x.woff2')`); a `local('Name')`-only face works on your machine but not in a cloud render, and `lint` flags it.

## Parameterization
- Declare copy/colors/media as variables on the `<html>` root: `data-composition-variables='[{"id":"headline","type":"string","label":"Headline","default":"…"}]'`.
- Bind without script: `data-var-text="headline"` on the element, or `var(--headline)` in CSS. For logic, read `window.__hyperframes.getVariables()` once at init.
- Override per render: `npx hyperframes render --variables '{"headline":"Q4 Report"}'` or `--variables-file`.

## Safe zones and size
- Size the composition from `data-width`/`data-height` on the root (not hardcoded CSS pixels elsewhere); size the scene root itself with `inset: 0`.
- Apply the safe-zone margins from `SKILL.md`. Enforce them with `npx hyperframes check --caption-zone "x0=0;y0=.82;x1=1;y1=1"` (fractional canvas coordinates) for the bottom caption band, and mark intentional exceptions with `data-layout-allow-caption-zone`.

## Minimal working composition
`index.html` — declares the variable, sets canvas size/duration, registers the root timeline:
```html
<html data-composition-variables='[{"id":"headline","type":"string","label":"Headline","default":"Hello"}]'>
  <body>
    <div id="main" data-composition-id="main" data-start="0" data-duration="4" data-width="1920" data-height="1080">
      <div id="intro" data-composition-id="intro" data-composition-src="compositions/intro.html"
           data-start="0" data-duration="4" data-track-index="1" data-width="1920" data-height="1080"></div>
    </div>
    <script>window.__timelines["main"] = gsap.timeline({paused: true});</script>
  </body>
</html>
```
`compositions/intro.html` — everything inside `<template>`; binds the variable with `data-var-text`, animates with a scene-local GSAP timeline:
```html
<template>
  <style>#root { position: absolute; inset: 0; background: #0A0A0A; }</style>
  <div id="root" data-composition-id="intro" data-width="1920" data-height="1080">
    <h1 id="headline" data-start="0.4" data-duration="3" data-var-text="headline"
        style="font-family: Inter; color: #FAFAFA;"></h1>
  </div>
  <script>
    const tl = gsap.timeline({paused: true});
    tl.fromTo('#headline', {opacity: 0, y: 20}, {opacity: 1, y: 0, duration: 0.3, ease: 'power2.out'}, 0.4);
    window.__timelines["intro"] = tl;
  </script>
</template>
```
Run `npx hyperframes lint` then `npx hyperframes check --json` after writing this; full attribute reference and lint rules are in the installed `hyperframes` skill's `references/format.md` if available locally, otherwise `npx hyperframes docs compositions`.
