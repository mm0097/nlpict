"""Check actual rendered paint and reproducible SVGs using only embedded fonts.

Run with --update after reviewing intentional changes to the visual fixtures.
The full catalogue and review PDF are compiled into build/theme-review/.
"""
from pathlib import Path
import argparse
import os
import re
import subprocess
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
TYPST = os.environ.get("TYPST", "typst")
OUTPUT = ROOT / "build/theme-review"
SNAPSHOTS = ROOT / "tests/visual"


def compile_file(source, output, theme, bundled=False):
    output.parent.mkdir(parents=True, exist_ok=True)
    command = [TYPST, "compile", "--jobs", "1", "--root", str(ROOT),
               "--package-path", str(OUTPUT / "empty-packages"),
               "--package-cache-path", str(OUTPUT / "empty-cache")]
    if theme is not None:
        command += ["--input", f"theme={theme}"]
    if bundled:
        command.append("--ignore-system-fonts")
    result = subprocess.run([*command, str(source), str(output)], capture_output=True, text=True)
    assert result.returncode == 0 and not result.stderr.strip(), result.stderr


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--update", action="store_true", help="Accept inspected visual fixture changes")
    args = parser.parse_args()
    SNAPSHOTS.mkdir(exist_ok=True)
    overrides = OUTPUT / "overrides.svg"
    compile_file(ROOT / "tests/theme-overrides.typ", overrides, "classic", bundled=True)
    shapes = [e for e in ET.parse(overrides).iter() if e.tag.endswith("path")]
    assert len(shapes) == 5, "An explicitly absent surface must emit no paint"
    assert shapes[0].get("fill") == "#123456" and shapes[0].get("stroke") is None
    assert shapes[1].get("fill") == "#fedcba" and shapes[1].get("stroke") == "#112233"
    assert shapes[2].get("fill") == "#abcdef" and shapes[2].get("stroke") == "#654321"
    assert shapes[3].get("fill") == "#aa7711" and shapes[3].get("stroke") is None
    assert shapes[4].get("fill") == "#fedcba" and shapes[4].get("stroke") == "#112233"
    highlights = OUTPUT / "highlights.svg"
    compile_file(ROOT / "tests/theme-highlights.typ", highlights, None, bundled=True)
    paints = [e for e in ET.parse(highlights).iter() if e.tag.endswith("path")]
    surfaces = [e.get("fill") for e in paints if e.get("fill") not in (None, "none")]
    assert surfaces[:7] == ["#d0d4d7", "#ede6ef", "#d0d4d7", "#e1ebe7",
                            "#fff1cc", "#efcecb", "#ffffff"], (
        "Document and local accents must tint surfaces; explicit role/global fills, "
        "transparent surfaces, and classic fills must retain their precedence"
    )
    assert surfaces[7:9] == ["#f5f8fa", "#7b9ead"], "Highlight must retain quantitative fills"
    assert surfaces[-4:] == ["#e1ebe7", "#ede6ef", "#ede6ef", "#e1ebe7"], (
        "Later selectors must win overlaps; auto must inherit the effective accent"
    )
    accent_only = [e for e in paints if e.get("stroke") == "#286b80"]
    assert len(accent_only) == 1 and accent_only[0].get("fill") in (None, "none"), (
        "An explicit highlight-fill: none must remove the selected surface"
    )
    default_fixture = OUTPUT / "paint-default.svg"
    compile_file(ROOT / "tests/theme-paint.typ", default_fixture, None, bundled=True)
    for theme in ("classic", "minimal"):
        multi = OUTPUT / f"multi-{theme}.svg"
        compile_file(ROOT / "tests/multi-highlights.typ", multi, theme, bundled=True)
        paths = [e for e in ET.parse(multi).iter() if e.tag.endswith("path")]
        accents = ("#875a91", "#34785c")
        outlines = [e for e in paths if e.get("stroke") in accents]
        assert {e.get("stroke") for e in outlines} == set(accents)
        assert sum(len(re.findall(r"[LlHhVvZz]", e.get("d", ""))) for e in outlines) == 13, (
            "Two differently colored neighboring rows need 13 unique boundary segments"
        )
        fills = [e.get("fill") for e in paths]
        if theme == "minimal":
            assert fills.count("#ede6ef") == fills.count("#e1ebe7") == 3
        else:
            assert "#ede6ef" not in fills and "#e1ebe7" not in fills
        reference = SNAPSHOTS / f"multi-{theme}.svg"
        if args.update:
            reference.write_bytes(multi.read_bytes())
        assert reference.read_bytes() == multi.read_bytes(), f"Visual change in {multi}"
        fixture = OUTPUT / f"paint-{theme}.svg"
        compile_file(ROOT / "tests/theme-paint.typ", fixture, theme, bundled=True)
        shapes = [e for e in ET.parse(fixture).iter() if e.tag.endswith("path")]
        if theme == "minimal":
            assert default_fixture.read_bytes() == fixture.read_bytes(), "Omitted theme must render as minimal"
            neurons = [e for e in shapes if e.get("fill") == "#d0d4d7"]
            assert len(neurons) == 5 and all(e.get("stroke") is None for e in neurons)
            assert any(e.get("fill") == "#e5e7e9" for e in shapes), "Filled neurons must dim"
            assert any(e.get("stroke") == "#286b80" for e in shapes), "Highlight needs an outline"
            assert any(e.get("fill") == "#dfe9ec" for e in shapes), "Highlight fill must follow the accent"
            # Six numerical weight boxes survive the minimalist styling.
            boxes = [e for e in shapes if e.get("d", "").strip().endswith("Z") and e.get("stroke") == "#858b90"]
            assert len(boxes) == 6, "Weight boxes must retain their borders"
        reference = SNAPSHOTS / f"{theme}.svg"
        if args.update:
            reference.write_bytes(fixture.read_bytes())
        assert reference.read_bytes() == fixture.read_bytes(), (
            f"Visual change in {theme}. Inspect {fixture} before running --update. "
            "Compiler/font changes can also change the SVG."
        )
        families = OUTPUT / f"families-{theme}.svg"
        compile_file(ROOT / "tests/theme-families.typ", families, theme, bundled=True)
        if theme == "minimal":
            paths = [e for e in ET.parse(families).iter() if e.tag.endswith("path")]
            masked = [e for e in paths if e.get("fill") == "#e7ebee"]
            assert masked and any(e.get("stroke-dasharray") for e in paths), "Mask borders must survive highlighting"
            assert any(e.get("fill") == "#7b9ead" for e in paths), "Quantitative endpoint must survive selection"
        reference = SNAPSHOTS / f"families-{theme}.svg"
        if args.update:
            reference.write_bytes(families.read_bytes())
        assert reference.read_bytes() == families.read_bytes(), f"Visual change in {families}"
        border_fixture = OUTPUT / f"matrix-borders-{theme}.svg"
        compile_file(ROOT / "tests/matrix-borders.typ", border_fixture, theme, bundled=True)
        root_group = ET.parse(border_fixture).getroot().find("{http://www.w3.org/2000/svg}g")
        paths = [e for e in root_group.iter() if e.tag.endswith("path")]
        accent = "#286b80" if theme == "minimal" else "#247b98"
        selected = [(i, e) for i, e in enumerate(paths) if e.get("stroke") == accent]
        ordinary = [i for i, e in enumerate(paths) if e.get("stroke") not in (None, accent)]
        fills = [i for i, e in enumerate(paths) if e.get("fill") not in (None, "none")]
        assert selected and min(i for i, _ in selected) > max([*ordinary, *fills], default=-1), (
            "Selection outlines must be painted above every cell fill and ordinary border"
        )
        if theme == "minimal":
            assert any(e.get("stroke-dasharray") for _, e in selected), "Selected masked boundaries stay dashed"
            assert any(not e.get("stroke-dasharray") for _, e in selected), "Ordinary selected boundaries stay solid"
        reference = SNAPSHOTS / f"matrix-borders-{theme}.svg"
        if args.update:
            reference.write_bytes(border_fixture.read_bytes())
        assert reference.read_bytes() == border_fixture.read_bytes(), f"Visual change in {border_fixture}"
        compile_file(ROOT / "docs/catalogue.typ", OUTPUT / f"catalogue-{theme}.pdf", theme)
    compile_file(ROOT / "tests/review/theme-review.typ", OUTPUT / "comparison.pdf", "classic")
    compile_file(ROOT / "tests/review/design-showcase.typ", OUTPUT / "showcase.pdf", "minimal")
    print("Passed: minimal default, rendered explicit/role/global precedence and none/auto, "
          "classic/minimal SVG snapshots, borderless fill/highlight/dim paint, "
          "multiple highlight colors and shared borders, accent-derived fills and overrides, "
          "weight boxes, bundled fonts, both complete catalogues and review PDF.")


if __name__ == "__main__":
    main()
