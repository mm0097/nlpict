#import "../lib.typ": *
#import "../src/core.typ": boundary, edge-geometry, cubic-point

#let aligned = tokenization-data("We can't wait.", ("We", "ca", "n't", "wait", "."))
#assert.eq(aligned.offsets, ((0, 2), (3, 5), (5, 8), (9, 13), (13, 14)))
#assert.eq(aligned.source-pieces, aligned.tokens)
#assert.eq(tokenization-data("ä ö", ("ä", "ö")).offsets, ((0, 1), (2, 3)))
#assert.eq(tokenization-data("é!", ("é", "!")).offsets, ((0, 1), (1, 2)))
#assert.eq(tokenization-data("👩‍💻!", ("👩‍💻", "!")).offsets, ((0, 1), (1, 2)))
#assert.eq(tokenization-data("a\tb\n", ("a", "b")).offsets, ((0, 1), (2, 3)))
#let normalized = tokenization-data("unhappy", ("un", "##happy"), offsets: ((0, 2), (2, 7)))
#assert.eq(normalized.source-pieces, ("un", "happy"))
#let subwords = subword-data(("unhappy", "cats"), (("un", "##happy"), ("cat", "##s")))
#assert.eq(subwords.flat-pieces, ("un", "##happy", "cat", "##s"))
#assert.eq(subwords.word-indices, (0, 0, 1, 1))
#assert.eq(subwords.ranges, ((0, 2), (2, 4)))

#let tokens = ("Ada", "Lovelace", "met", "Alan", "Turing")
#let entities = (span(0, 2, "PER"), span(3, 5, "PER"))
#let tags = ("B-PER", "I-PER", "O", "B-PER", "I-PER")
#assert.eq(bio-tags(tokens, entities), tags)
#assert.eq(bio-tags(tokens, bio-spans(tags)), tags)
#assert.eq(bio-spans(("B-X", "B-X")), (span(0, 1, "X"), span(1, 2, "X")))
#assert.eq(bio-spans(("O", "O")), ())
#assert.eq(bio-tags(("a", "b"), ()), ("O", "O"))
#let nested = span-data(("New", "York", "University"), (span(0, 3, "ORG"), span(0, 2, "LOC")))
#assert.eq(nested.bio, none)
#assert.eq(nested.flat, false)
#assert(nested.spans.at(0).lane > nested.spans.at(1).lane)
#let crossing = span-data(("a", "b", "c"), (span(0, 2, "X"), span(1, 3, "Y")))
#assert(crossing.spans.at(0).lane != crossing.spans.at(1).lane)
#assert.eq(span-data(("a",), ((start: 0, end: 1, label: "X"),)).bio, ("B-X",))

#let sentence = ("She", "enjoys", "natural", "language", "processing", ".")
#let heads = (1, none, 3, 4, 1, 1)
#let relations = ("nsubj", "root", "amod", "compound", "obj", "punct")
#let tree = dependency-data(sentence, heads, relations)
#assert.eq(tree.root, 1)
#assert.eq(tree.projective, true)
#assert.eq(tree.arcs.len(), 5)
#assert(not dependency-data(("A", "B", "C", "D"), (2, 3, none, 2), ("dep", "dep", "root", "dep")).projective)
// A root enclosed by another arc is non-projective even without crossing
// ordinary token-token edges: the artificial root edge must be counted.
#assert(not dependency-data(("A", "B", "C"), (1, none, 0), ("dep", "root", "dep")).projective)
#assert(dependency-data(("A",), (none,), ("root",)).projective)
#assert.eq(boundary(anchor("p", (2, 3)), (1, 1)), (2, 3))

#let syntax = dependency-scene(sentence, heads, relations)
#let lookup = syntax.nodes.map(n => (n.id, n)).to-dict()
#let curves = syntax.edges.filter(e => e.bend != 0).map(e => edge-geometry(lookup.at(e.from), lookup.at(e.to), e))
#for curve in curves {
  assert(curve.points.at(2).at(1) > 0.05 and curve.points.at(3).at(1) > 0.05)
  let p = curve.points.at(0)
  let q = curve.points.at(1)
  let left = calc.min(p.at(0), q.at(0))
  let right = calc.max(p.at(0), q.at(0))
  assert(not (left < lookup.at("root").at.at(0) and lookup.at("root").at.at(0) < right))
  for inner in curves {
    if inner == curve { continue }
    let ip = inner.points.at(0)
    let iq = inner.points.at(1)
    let il = calc.min(ip.at(0), iq.at(0))
    let ir = calc.max(ip.at(0), iq.at(0))
    assert(not ((left < il and il < right and right < ir) or (il < left and left < ir and ir < right)),
      message: "Projective arcs have interleaving endpoint ports")
    if left <= il and ir <= right {
      for i in range(1, 40) {
        let sample = cubic-point(..inner.points, i / 40)
        let t = (sample.at(0) - p.at(0)) / (q.at(0) - p.at(0))
        assert(cubic-point(..curve.points, t).at(1) >= sample.at(1) - 0.000001,
          message: "Projective nested dependency arcs cross")
      }
    }
  }
}

#set page(width: auto, height: auto)
#context {
  set text(font: "New Computer Modern Math", size: 11pt)
  for edge in syntax.edges.filter(e => e.bend != 0) {
    let geometry = edge-geometry(lookup.at(edge.from), lookup.at(edge.to), edge)
    let center = (geometry.label.at(0) + edge.label-offset.at(0), geometry.label.at(1) + edge.label-offset.at(1))
    let size = measure(box(inset: 1.5pt, edge.body))
    for curve in curves {
      for i in range(101) {
        let sample = cubic-point(..curve.points, i / 100)
        assert(not (calc.abs(sample.at(0) - center.at(0)) < size.width / 1cm / 2
          and calc.abs(sample.at(1) - center.at(1)) < size.height / 1cm / 2),
          message: "A dependency arc crosses a relation label")
      }
    }
  }
  for part in (
    tokenization-scene("We can't wait.", ("We", "ca", "n't", "wait", ".")),
    subword-scene(("unhappy", "cats"), (("un", "##happy"), ("cat", "##s"))),
    span-scene(tokens, entities), syntax,
  ) {
    let normal = measure(render(part))
    for variant in (render(part, blank: ("offsets", "pieces", "bio", "relations")),
      render(part, highlight: ("token/0", "word/0", "spans/0", "arc/4"), dim: true)) {
      let size = measure(variant)
      assert.eq(size.width, normal.width)
      assert.eq(size.height, normal.height)
    }
  }
  [Text alignments, BIO round trips, dependency geometry, and teaching layouts passed.]
}
