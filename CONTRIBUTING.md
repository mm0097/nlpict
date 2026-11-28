# Developing nlpict

Run these commands from the repository root. Development requires Python 3.11+,
Typst 0.15.0+, and Helvetica installed for documentation headings and descriptions.
Everything inside diagrams uses Typst's bundled New Computer Modern Math.
No Python packages or drawing dependencies are required.

```sh
make check
make check-docs
make catalogue
make previews
make examples
```

`make check` covers direct source imports, numerical computations, geometry,
weight labels, text annotations, exercises, highlights, staged reveals,
transformer calculations, RoPE invariants, normalization, cache shapes,
LSTM/recurrent label clearance, and invalid-input diagnostics.

`make check-docs` also compiles every Typst code block in the README, all galleries,
and the catalogue from an isolated source checkout, and verifies local README
links, including PNG previews. Both checks use an empty package cache to catch
unintended dependencies. Temporary validation files are cleaned automatically.

`make catalogue` writes `docs/catalogue.pdf`. `make previews` regenerates the
README's PNGs in `docs/previews/` from the catalogue snippets in `docs/examples/`.
Commit these previews so GitHub displays them directly. `make examples` writes
additional PNGs and SVGs under the ignored `build/` directory.

To test a different compiler, set `TYPST`:

```sh
make check-docs TYPST=/path/to/typst
```
