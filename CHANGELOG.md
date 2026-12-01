# Changelog

## v0.2.0

Design system and visual modernization across the existing diagram families.

- Add immutable `classic` and `minimal` theme records, composable `theme()`
  overrides, semantic component roles, and document presets via `themed()`.
- Make minimal the default across all existing diagram families and the base
  for custom `theme()` overrides. Retain `classic` as an explicit compatibility
  option through `theme: classic` or document presets via `themed("classic")`.
- Style minimal networks with pale gray (`#d0d4d7`) borderless neurons, thin connections,
  and outlined weight boxes. Architecture labels and arrowheads are optional;
  numerical weights, biases, and directions remain available.
- Separate text and mathematical typography. Minimal uses bundled sans-serif
  text and the bundled math font's sans-serif alphabet, with overrides and
  document inheritance supported.
- Use one typography context for rendering and measured layouts, including
  weighted networks. Grow automatic layer spacing to fit long captions.
- Derive minimal highlight fills from the effective highlight color, including
  document presets and per-diagram overrides. Preserve explicit `highlight-fill`
  overrides and quantitative scale colors; expose `highlight-tint` strength.
- Support multiple highlight colors in one diagram through selector-to-color
  dictionaries, with later entries winning overlaps. Preserve separate matrix
  region outlines, shared-edge paint order, masking dashes, and teaching layouts.
- Make minimal highlights visible on borderless neurons and dim painted fills.
  Preserve blank, hidden, and completed diagram bounds.
- Apply semantic styling to recurrent cells, transformers, text representations,
  matrices, attention, generation diagrams, and automata.
- Centralize attention color scales with fixed [0, 1] bounds, numeric swatches,
  contrasting value text, and dashed masks. Selection preserves quantitative fill.
- Paint shared matrix edges once and draw selection outlines after every cell
  fill and ordinary border, in both themes. Masked boundaries retain dashes and
  continuous dash phase under highlighting.
- Measure vocabulary headers and titles, including horizontal and vertical
  clearance. Grow built-in rectangular components to retain the requested font
  size; explicit fixed dimensions remain available.
- Resize NER and dependency tokens from actual text measurements. Brackets,
  ports, routes, and enclosures follow resized boxes; projective dependency arcs
  retain nesting and relation labels clear the curves.
- Add offset-label lanes when needed without changing source offsets.
- Add theme/layout assertions, reproducible SVG fixtures, dual-theme catalogue
  compilation, cross-family comparisons, and a six-page visual showcase.
- Consolidate public examples in the catalogue and its figure snippets. Remove
  duplicate standalone galleries and the old gallery PDF; retain design review
  documents as developer fixtures in `tests/review/`.
- Replace separate README previews with one landscape diagram overview.
- Remove the Makefile and focus contribution guidance on package-specific checks.

Compatibility: existing calls remain compilable, with minimal styling by default.
Use `theme: classic` (or `themed("classic")`) to retain v0.1.0 styling; custom
overrides can use `theme(base: classic, ...)`. No numerical algorithms change,
and no drawing dependency is added. Explicit `none` removes paint; `auto` inherits theme values.
Long captions can widen automatically spaced networks under either theme.
Header-aware tables and automatically sized component boxes can change figure bounds;
blank, completed, highlighted, and staged variants retain identical layouts.

