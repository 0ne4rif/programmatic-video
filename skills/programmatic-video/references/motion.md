# Motion Design Defaults

Tested with: Remotion 4.0.x `spring()` / GSAP 3.x. All numbers at 30fps — scale proportionally for 60fps (×2) or other frame rates.

Use these as defaults so every motion decision in the blueprint has a concrete number, not a generic label like "animation."

## Durations
- **Entrance/exit:** 8–15 frames (0.27–0.5s).
- **Scene transitions:** 10–20 frames (0.33–0.67s).
- **Stagger between list items / words:** 3–5 frames between each.

## Easing
- **Entrances:** ease-out (fast start, settles in).
- **Exits:** ease-in (slow start, accelerates away).
- **Remotion `spring()` with no bounce:** `spring({frame, fps, config: {damping: 200}})`. Raise `damping` further, or add `mass`, to slow it down without adding overshoot.
- **GSAP equivalents:** `power2.out` for entrances, `power2.in` for exits.

## Text on screen
- Reading speed: about 2.5–3 words/second.
- Hold time = `(word_count / 2.5) + 0.5s` buffer.
- Never hold a caption or headline under 1s, even if the words/second math says less.

## Composition
- One focal point per scene — don't animate two unrelated elements at once.
- For 9:16 social, the hook (headline, first visual beat) must land within the first 1–2s or viewers scroll past.

## Transitions between scenes
- Remotion: `@remotion/transitions`'s `<TransitionSeries>` (e.g. `fade()`, `slide()`) instead of hand-rolled opacity math across sequence boundaries.
- Hyperframes/GSAP: crossfade on the master timeline (`gsap.timeline()`), not two separately-timed tweens.

## Writing the blueprint's motion column
Name the motion, not the category: direction, distance/scale, duration in frames, and easing. Example:

> "Headline slides up 40px, 12f ease-out; logo scales 0.9→1, spring (damping 200)."

not:

> "Hook animation."
