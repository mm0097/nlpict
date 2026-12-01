# Contributing to nlpict

Keep numerical calculations, scene construction, and rendering separate. Styling
belongs in semantic theme roles rather than individual diagram constructors.
Measure labels with the same typography used to render them. Preserve the layout
of blank, hidden, highlighted, and completed teaching views; `auto` inherits and
`none` remains an explicit absence.

Run the package checks before submitting changes:

```sh
python3 scripts/check.py
python3 scripts/build.py check
python3 scripts/check-themes.py
```

These cover numerical results, geometry, invalid inputs, embedded documentation
snippets, local links, and rendered behavior under both themes. Checks use empty
package caches; SVG fixtures use bundled fonts. Documentation uses Helvetica.

Inspect rendered changes before updating `tests/visual/*.svg`:

```sh
python3 scripts/check-themes.py --update
```

Fixtures were generated with Typst 0.15.1. Compiler changes may alter glyph paths
or SVG serialization. Keep quantitative attention scales fixed to [0, 1], retain
mask dashes, and check shared matrix borders and label clearance.

The catalogue source is `docs/catalogue.typ`; its figure snippets are in
`docs/examples/`. The README overview source is `docs/overview.typ`, with its sole
preview image at `docs/previews/overview.png`. Keep generated documentation assets
in sync with their sources. Developer comparison and showcase sources live in
`tests/review/`; their generated outputs belong under the ignored `build/` folder.
