"""Compile isolated package imports and verify geometry and failure diagnostics."""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile
import tomllib

ROOT = Path(__file__).resolve().parents[1]
TYPST = os.environ.get("TYPST", "typst")


def run(args, expected=None):
    result = subprocess.run([TYPST, "compile", *map(str, args)], capture_output=True, text=True)
    if expected is None:
        assert result.returncode == 0, result.stderr
    else:
        assert result.returncode != 0 and expected in result.stderr, (
            f"Expected diagnostic {expected!r}; exit status {result.returncode}.\n{result.stderr}"
        )


def main():
    manifest = tomllib.loads((ROOT / "typst.toml").read_text())["package"]
    assert manifest["name"] == "nlpict" and manifest["version"] == "0.2.0"
    # A completely empty package cache proves compilation needs no dependencies.
    with tempfile.TemporaryDirectory(prefix="nlpict-") as directory:
        temp = Path(directory)
        package = temp / "nlpict"
        package.mkdir(parents=True)
        for name in ("lib.typ", "src", "typst.toml", "LICENSE", "README.md"):
            source = ROOT / name
            if source.is_dir():
                shutil.copytree(source, package / name)
            else:
                shutil.copy2(source, package / name)
        options = ["--root", temp, "--package-path", temp / "packages", "--package-cache-path", temp / "empty-cache"]
        source = temp / "smoke.typ"
        header = '#import "nlpict/lib.typ": *\n#set page(width: 24cm, height: auto)\n#set text(font: "Helvetica")\n'
        source.write_text(header + '''
#diagram((state("q", initial: true, accepting: true),), edges: (transition("q", "q", body: $epsilon$),))
#network((1, 3, 2), labels: (([x],), ([a], [b], [c]), ([u], [v])))
#recurrent(((input: $x$, output: $y$),))
#recurrent(((input: $x_1$,), (input: $x_2$, output: $y$)), memory: true, cell: [LSTM])
#lstm-cell()
#lstm-cell(detail: "compact")
#diagram((node("a", [A], at: (-3, -2), shape: "rect"), node("b", [B], at: (3, 2))),
  edges: (transition("a", "b", via: ((-3, 2),)),),
  enclosures: (enclosure((-4, -3), (4, 3)),))
#render(token-row(("the", "cat")), highlight: "tokens/1", dim: true)
#render(matrix-grid(((1, 2), (3, 4))), highlight: "matrix/col/1")
#render(vector((0.2, 0.8)), blank: "vector/0")
#embedding-lookup(("the", "cat"), ((1, 2), (3, 4)), "cat")
#attention((1, 0), ((1, 0), (0, 1)), ((2, 0), (0, 2)), mask: (1,), highlight: "item/0")
#cbow(("the", "sleeps"), "cat")
#skip-gram("cat", ("the", "sleeps"))
#qkv-projection(((1, 0), (0, 1)), ((1,), (0,)), ((0,), (1,)), ((1, 0), (0, 1)))
#attention-calculation(((1, 0), (0, 1)), ((1,), (0,)), ((0,), (1,)), ((1, 0), (0, 1)))
#tokenization("Hi!", ("Hi", "!"), highlight: "token/1")
#subword-tokenization(("cats",), (("cat", "##s"),))
#span-annotations(("Ada", "Lovelace"), (span(0, 2, "PER"),))
#dependencies(("She", "sleeps"), (1, none), ("nsubj", "root"), blank: "relations")
#gru-cell(highlight: "reset-path", dim: true)
#gru-calculation((1,), (0.5,), ((1, -1, 2),), ((0.5, 1, -1),), blank: "answers")
''')
        run([*options, source, temp / "smoke.svg"])
        cases = [
            ('#diagram((state("q"), state("q")))', "duplicate node id"),
            ('#diagram((state("q"),), edges: (transition("q", "missing"),))', "unknown transition endpoint"),
            ('#diagram((state("a"), state("b")), edges: (transition("a", "b"),))', "different positions"),
            ('#state("bad", size: (-1, 1))', "two positive numbers"),
            ('#state("bad", size: (1, 2))', "equal width and height"),
            ('#transition("a", "b", label-position: 2)', "between 0 and 1"),
            ('#transition("a", "b", via: ((1, 1),), bend: 1)', "choose via or bend"),
            ('#network((2, 2), weights: (((1,), (2,)),))', "weights must have shape"),
            ('#network((2, 2), biases: ((1,),))', "bias count"),
            ('#network((2, 2), labels: (([x],), ([a], [b])))', "node label count"),
            ('#recurrent(())', "at least one step"),
            ('#lstm-cell(detail: "invalid")', "expanded or compact"),
            ('#embedding-data(("cat",), ((1, 2),), "dog")', "not in the vocabulary"),
            ('#embedding-data(("cat", "cat"), ((1,), (2,)), "cat")', "must be unique"),
            ('#embedding-data(("cat", "dog"), ((1, 2),), "cat")', "one equal-length numeric row"),
            ('#attention-data((1, 2), ((1,),), ((1,),))', "key dimensions"),
            ('#attention-data(("x",), ((1,),), ((1,),))', "finite numeric vector"),
            ('#attention-data((calc.inf,), ((1,),), ((1,),))', "finite numeric vector"),
            ('#attention-data((1,), ((1,), (2,)), ((1,),))', "value vector per key"),
            ('#attention-data((1,), ((1,),), ((1,),), mask: (0,))', "mask every key"),
            ('#attention-data((1,), ((1,),), ((1,),), mask: (2,))', "valid zero-based"),
            ('#attention-data((1,), ((1,),), ((1,),), scale: 0)', "finite and positive"),
            ('#attention((1,), ((1,),), ((1,),), stage: "bad")', "attention stage"),
            ('#matrix-grid(((1,), (1, 2)))', "equal lengths"),
            ('#diagram((state("q"),), highlight: (1,))', "selectors must"),
            ('#network((1, 1), highlight: ("layer/0": "purple"))', "highlight dictionary values must be colors or auto"),
            ('#cbow-data(((1,), (1, 2)))', "context embeddings"),
            ('#embedding-data(("cat", "dog"), ((1,), (2, 3)), "cat")', "one equal-length numeric row"),
            ('#cbow-data(((1,),), pooling: "max")', "mean or sum"),
            ('#cbow-data(((1, 2),), output-weights: ((1,),))', "output weights must have shape"),
            ('#skip-gram-data(())', "finite numeric center embedding"),
            ('#cbow(("the", "cat"), "sleeps", embeddings: ((1, 2),))', "one embedding per context"),
            ('#cbow(("the",), "cat", output-weights: ((1, 2),), vocabulary: ("cat", "the"))', "require numeric context"),
            ('#skip-gram("cat", ("dog",), embedding: (1,), output-weights: ((1,),), vocabulary: ("the",))', "every context word"),
            ('#qkv-data(((1, 2),), ((1,),), ((1,),), ((1,),))', "row per input dimension"),
            ('#qkv-data(((1,),), ((1, 2),), ((1,),), ((1,),))', "query and key dimensions"),
            ('#qkv-projection(((1,),), ((1,),), ((1,),), ((1,),), cell: ("Q", 2, 0))', "cell is out of range"),
            ('#attention-calculation(((1,),), ((1,),), ((1,),), ((1,),), query-index: 1)', "query-index is out of range"),
            ('#attention-calculation(((1,),), ((1,),), ((1,),), ((1,),), key-index: -1)', "key-index is out of range"),
            ('#tokenization-data("cat!", ("cat",))', "source uncovered"),
            ('#tokenization-data("cat", ("dog",))', "does not match source"),
            ('#tokenization-data("cat", ("c", "at"), offsets: ((0, 2), (1, 3)))', "non-overlapping"),
            ('#tokenization-data("cat", ("cat",), offsets: ((0, 4),))', "half-open source ranges"),
            ('#subword-data(("cat", "dog"), (("cat",),))', "piece array per word"),
            ('#subword-data(("cat",), ((),))', "piece array per word"),
            ('#span(1, 1, "X")', "half-open token range"),
            ('#span-data(("a",), (span(0, 2, "X"),))', "beyond tokens"),
            ('#span-data(("a", "b"), (span(0, 2, "X"), span(1, 2, "Y")), bio: true)', "one BIO row"),
            ('#bio-spans(("I-PER",))', "continue the same entity"),
            ('#bio-spans(("B-PER", "I-LOC"))', "continue the same entity"),
            ('#bio-spans(("B-",))', "BIO tags must"),
            ('#dependency-data(("a", "b"), (none, none), ("root", "root"))', "exactly one root"),
            ('#dependency-data(("a", "b", "c"), (1, 0, none), ("dep", "dep", "root"))', "contain a cycle"),
            ('#dependency-data(("a", "b"), (2, none), ("dep", "root"))', "valid zero-based head"),
            ('#dependency-data(("a", "b"), (1, none), ("root",))', "one dependency relation"),
            ('#gru-data((), (0,), ((0, 0, 0),), ((0, 0, 0),))', "finite numeric vectors"),
            ('#gru-data((1,), (0,), ((1, 2),), ((0, 0, 0),))', "input weights must have shape"),
            ('#gru-data((1,), (0,), ((1, 2, 3),), ((0, 0),))', "hidden weights must have shape"),
            ('#gru-data((1,), (0,), ((1, 2, 3),), ((0, 0, 0),), input-bias: (0,))', "bias vectors must contain"),
            ('#gru-cell(stage: "invalid")', "GRU stage must"),
            ('#mask-data(0)', "mask length"),
            ('#mask-data(3, valid-length: 0)', "valid-length"),
            ('#mask-data(3, kind: "wrong")', "mask kind"),
            ('#mask-data(3, kind: "prefix", prefix-length: 4)', "prefix-length"),
            ('#attention-matrix-data(((1,),), ((1,),), ((1,),), mask: ((true,),))', "mask every key"),
            ('#attention-matrix-data(((1,),), ((1,),), ((1,),), mask: ((0,),))', "boolean matrix"),
            ('#attention-matrix-data(((1,),), ((1,), (2,)), ((1,), (2,)), causal: true)', "equal query and key lengths"),
            ('#multi-head-data(((1,),), (), ((1,),))', "each head"),
            ('#rotary-data(((1, 2, 3),))', "even width"),
            ('#rotary-data(((1, 2),), positions: ())', "one finite position"),
            ('#normalization-data(((1, 2),), epsilon: 0)', "epsilon"),
            ('#normalization-data(((1, 2),), gain: (1,))', "gain and bias"),
            ('#normalization-data(((1e200, -1e200),))', "statistics overflowed"),
            ('#feed-forward-data(((1,),), ((1,),), ((1,),), activation: "wrong")', "activation must"),
            ('#feed-forward-data(((1,),), ((1,),), ((1,),), gate-weights: ((1, 2),))', "gate width"),
            ('#residual-data(((1,),), ((1, 2),))', "identical finite shapes"),
            ('#multi-head-attention(heads: 3, kv-heads: 2)', "positive multiple"),
            ('#multi-head-attention(heads: 3, model-size: 8)', "divisible"),
            ('#transformer-block(kind: "wrong")', "block kind"),
            ('#transformer(position: "wrong")', "position method"),
            ('#language-model-data((1,), ((1,),), target: 1)', "vocabulary index"),
            ('#teacher-forcing(())', "teacher forcing"),
            ('#kv-cache(("x",), kv-heads: 0)', "cache dimensions"),
            ('#attention-map(((1.1,),))', "between zero and one"),
            ('#attention-map(((1,),), mask: ((true,),))', "zero weight"),
        ]
        for index, (body, expected) in enumerate(cases):
            source.write_text(header + body)
            run([*options, source, temp / f"negative-{index}.svg"], expected=expected)
        run(["--root", ROOT, ROOT / "tests/geometry.typ", temp / "geometry.svg"])
        run(["--root", ROOT, ROOT / "tests/weight-labels.typ", temp / "weight-labels.svg"])
        run(["--root", ROOT, ROOT / "tests/nlp.typ", temp / "nlp.svg"])
        run(["--root", ROOT, ROOT / "tests/word2vec-projections.typ", temp / "word2vec-projections.svg"])
        run(["--root", ROOT, ROOT / "tests/text-structure.typ", temp / "text-structure.svg"])
        run(["--root", ROOT, ROOT / "tests/gru.typ", temp / "gru.svg"])
        run(["--root", ROOT, ROOT / "tests/transformers.typ", temp / "transformers.svg"])
        run(["--root", ROOT, ROOT / "tests/themes.typ", temp / "themes.svg"])
        print(f"Passed: isolated imports, geometry, NLP calculations, text structure, recurrent cells, transformers and teaching layouts, {len(cases)} invalid-input checks.")


if __name__ == "__main__":
    main()
