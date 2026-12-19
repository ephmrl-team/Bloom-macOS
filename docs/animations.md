# Animations and Liquid Glass

Read this before touching motion, transitions or anything that reacts to keyboard input.

## Motion rules

- Prefer compositor-only properties: `opacity`, `offset`, `scale`, `blur`, `rotation`. Avoid animating layout
  sizes (`frame`, `padding`, text width) — they force a layout pass every frame and can make text jump or
  re-wrap.
- Prefer one explicit animation per state change: `withAnimation(.smooth(duration: 0.235))`. Keep each
  animation scoped to its own value and avoid competing animations on the same property.
- Respect Reduce Motion: read `@Environment(\.accessibilityReduceMotion)` and drop travel/blur, keep opacity.
- Keep the animated value small and local: put a per-frame value (audio level, hover progress) in a tiny
  `@Observable` model that only the animating view reads, so the rest of the screen is not invalidated.
- Do not start an animation inside `body`. Compute the target in the model, animate from the event handler.
- Enter sends and Shift+Enter inserts a newline; composer height changes happen on typing, not during a
  transition.

## Liquid Glass

- Liquid Glass APIs are macOS 26+ only. Every use must be wrapped in `#available(macOS 26, *)` with a clean
  macOS 15 fallback built from `Theme` surfaces and standard materials.
- Group glass elements in one `GlassEffectContainer(spacing:)` and give each element an identity with
  `.glassEffectID("messageInput", in: namespace)` so morphing between states is a container transition
  rather than a cross-fade.
- Prefer system glass button styles over a hand-rolled blur capsule. Progressive blur is not connected yet
  and will be added later as a separate package; do not hand-roll a variable blur in the meantime.
- Test motion in both appearances (light and dark) and with Reduce Motion enabled.
