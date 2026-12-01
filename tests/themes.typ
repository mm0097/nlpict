#import "../lib.typ": *
#import "../src/themes.typ": property, typography, scale-color, scale-text
#import "../src/weight-labels.typ": layout-weights, overlaps
#import "../src/core.typ": fit-columns, edge-label-at, fit-label-rows, fit-rows, fit-nested-curves, fit-edge-labels, edge-geometry, cubic-point, grid-outlines, grid-edges
#set page(width: auto, height: auto)

// Resolution tests include intentional absence, inheritance, and deep merging.
#let custom = theme(base: minimal, global: (fill: red), components: (
  neuron: (fill: auto), state: (stroke: 1pt + black),
))
#assert.eq(property(custom, "neuron", "fill"), red)
#assert.eq(property(custom, "neuron", "stroke"), none)
#assert.eq(property(custom, "neuron", "fill", explicit: none), none)
#assert.eq(property(custom, "neuron", "fill", explicit: blue), blue)
#assert.eq(property((global: (:), components: (:)), "unknown", "fill", fallback: white), white)
#assert(property(minimal, "state", "stroke") != none)
#assert.eq(property(minimal, "state", "fill"), none)
#assert.eq(state("q").role, "state")
#assert.eq(node("n", [], role: "neuron").role, "neuron")
#let preset = themed("minimal")
#assert.eq(theme(), minimal)

// Numerical columns must reserve space for vocabulary headers, including
// adjacent "cat" / "sleeps" and longer labels at larger text sizes.
#for t in (classic, minimal) {
  for size in (11pt, 18pt) {
    typography(theme: t, text-size: size, context {
      let vocabulary = ("the", "cat", "sleeps", "representation")
      let m = matrix-grid(((1, 0, -1, 2),), column-labels: vocabulary)
      let fit = fit-columns(m.nodes, (), (), 1cm)
      let headers = fit.nodes.filter(n => "column-header" in n)
      for (i, header) in headers.enumerate() {
        let cell = fit.nodes.find(n => n.at("column-key", default: none) == header.column-header)
        assert(cell.size.at(0) * 1cm >= measure(header.body).width + 2 * (measure(box(width: 0.75em)).width + 0.8pt) - 0.001pt)
        if i > 0 {
          let previous = headers.at(i - 1)
          assert((header.at.at(0) - previous.at.at(0)) * 1cm >
            (measure(header.body).width + measure(previous.body).width) / 2 + 4pt)
        }
      }
      assert.eq(measure(render(m, theme: t, text-size: size)),
        measure(render(m, theme: t, text-size: size, blank: "matrix")))
      let fixed = matrix-grid(((1, 2),), column-labels: ("cat", "sleeps"), auto-width: false)
      assert.eq(fit-columns(fixed.nodes, (), (), 1cm).nodes.first().size, (0.9, 0.65))
    })
  }
}

// Classic color values remain exact; custom palettes use the same normalized
// values and masks without changing a numerical result.
#for i in range(17) {
  let w = i / 16
  assert.eq(scale-color(classic, "attention", w), rgb(int(calc.round(255 - 80 * w)),
    int(calc.round(255 - 40 * w)), int(calc.round(255 - 25 * w))))
}
#let palette = theme(base: minimal, scales: (attention: (start: white, end: black)))
#assert.eq(scale-color(palette, "attention", 0), rgb(white))
#assert.eq(scale-color(palette, "attention", 1), rgb(black))
#assert.eq(scale-text(palette, "attention", black), white)
#assert.eq(scale-text(palette, "attention", white), black)
#assert.eq(scale-color(palette, "attention", 0, masked: true), minimal.scales.attention.masked)

#assert.eq(token-row(("cat",)).nodes.first().role, "token")
#assert.eq(matrix-grid(((1,),)).nodes.first().role, "matrix-cell")
#assert.eq(lstm-scene().nodes.find(n => n.id == "f").role, "gate")
#assert.eq(lstm-scene().nodes.find(n => n.id == "add").role, "operator")
#assert.eq(lstm-scene().nodes.find(n => n.id == "c-branch").role, "junction")
#assert.eq(transformer-block-scene().nodes.find(n => n.id == "attention/norm").role, "normalization")
#assert.eq(transformer-block-scene().nodes.find(n => n.id == "attention/operation").role, "attention")

// Union outlines suppress internal highlighted grid lines, including diagonal
// and disconnected selections. Each returned path is closed.
#let grid = matrix-grid(((1, 2), (3, 4)))
#assert.eq(grid-outlines(grid.nodes.slice(0, 2)).len(), 1)
#assert.eq(grid-outlines((grid.nodes.first(), grid.nodes.last())).len(), 2)
#assert.eq(grid-outlines(grid.nodes).len(), 1)
#let borders = grid-edges(matrix-grid(((1, 2, 3), (4, 5, 6), (7, 8, 9))).nodes.map(n => (
  ..n, grid-stroke: 0.8pt + black, grid-highlight: "matrix/row/1" in n.tags,
  grid-priority: 1, grid-dashed: false, grid-highlight-stroke: (paint: blue, thickness: 1pt),
)))
#assert.eq(borders.len(), 24)
#assert.eq(borders.values().filter(e => e.selected).len(), 8)
// Different-color neighbors retain their dividing border. It is emitted once
// with the later group's accent, even when cells are supplied in reverse order.
#let colored-cells = matrix-grid(((1, 2, 3), (4, 5, 6), (7, 8, 9))).nodes.enumerate().map(((i, n)) => (
  ..n, grid-stroke: 0.8pt + black, grid-highlight: i < 6,
  grid-accent: if i < 3 { purple } else { green }, grid-rank: if i < 3 { 0 } else { 1 },
  grid-priority: 1, grid-dashed: false,
  grid-highlight-stroke: (paint: if i < 3 { purple } else { green }, thickness: 1pt),
))
#assert.eq(grid-outlines(colored-cells.filter(n => n.grid-highlight)).len(), 2)
#for cells in (colored-cells, colored-cells.rev()) {
  let edges = grid-edges(cells).values()
  assert.eq(edges.filter(e => e.selected).len(), 13)
  let shared = edges.filter(e => e.owners.len() == 2 and e.owners.all(n => n.grid-highlight)
    and e.owners.map(n => n.grid-accent).dedup().len() == 2)
  assert.eq(shared.len(), 3)
  assert(shared.all(e => e.stroke.paint == green))
}
// A selected unmasked cell can share its boundary with a masked neighbor.
// The neighbor's dash pattern wins on that edge, regardless of paint order.
#for reversed in (false, true) {
  let cells = grid.nodes.slice(0, 2).enumerate().map(((i, n)) => (
    ..n, grid-stroke: (paint: black, thickness: 0.8pt, dash: if i == 1 { "dashed" } else { none }),
    grid-highlight: i == 0, grid-priority: 1, grid-dashed: i == 1,
    grid-highlight-stroke: (paint: blue, thickness: 1pt),
  ))
  let shared = grid-edges(if reversed { cells.rev() } else { cells }).values().filter(e => e.owners.len() == 2)
  assert.eq(shared.len(), 1)
  assert(shared.first().selected)
  assert.eq(stroke(shared.first().stroke).paint, blue)
  assert(stroke(shared.first().stroke).dash not in (auto, none))
}
#for outline in grid-outlines(grid.nodes) {
  assert(calc.abs(outline.points.first().at(0) - outline.points.last().at(0)) < 0.000001)
  assert(calc.abs(outline.points.first().at(1) - outline.points.last().at(1)) < 0.000001)
}

// Wide dependency tokens retain full-size type, nested arches do not cross,
// and measured relation labels stay clear of all arcs at different font sizes.
#for t in (classic, minimal) {
  for size in (11pt, 18pt) {
    typography(theme: t, text-size: size, context {
      let part = dependency-scene(("She", "enjoys", "computational", "language", "processing", "."),
        (1, none, 3, 4, 1, 1), ("nsubj", "root", "amod", "compound", "obj", "punct"))
      let cols = fit-columns(part.nodes, part.edges, (), 7mm, theme: t)
      let rows = fit-rows(cols.nodes, cols.edges, (), 7mm, theme: t)
      let fit = fit-nested-curves(rows.nodes, rows.edges)
      let lookup = fit.nodes.map(n => (n.id, n)).to-dict()
      let geometry = fit.edges.map(e => edge-geometry(lookup.at(e.from), lookup.at(e.to), e))
      for n in fit.nodes.filter(n => n.role == "token") {
        assert(measure(n.body).width <= n.size.at(0) * 7mm * 0.85 + 0.001pt)
        assert(measure(n.body).height <= n.size.at(1) * 7mm * 0.85 + 0.001pt)
      }
      let curves = geometry.filter(g => g.kind == "curve")
      for parent in curves {
        let p = parent.points.at(0)
        let q = parent.points.at(1)
        for child in curves {
          if parent == child { continue }
          let a = child.points.at(0)
          let b = child.points.at(1)
          if calc.min(p.at(0), q.at(0)) <= calc.min(a.at(0), b.at(0)) and calc.max(a.at(0), b.at(0)) <= calc.max(p.at(0), q.at(0)) {
            for i in range(1, 30) {
              let point = cubic-point(..child.points, i / 30)
              let t = (point.at(0) - p.at(0)) / (q.at(0) - p.at(0))
              assert(cubic-point(..parent.points, t).at(1) >= point.at(1) - 0.000001)
            }
          }
        }
      }
      let positions = fit-edge-labels(fit.nodes, fit.edges, geometry, 7mm)
      for edge in fit.edges.filter(e => e.at("measured-label", default: false)) {
        let center = positions.at(edge.id)
        let m = measure(box(inset: 1.5pt, edge.body))
        for curve in curves {
          for i in range(101) {
            let point = cubic-point(..curve.points, i / 100)
            assert(calc.abs(point.at(0) - center.at(0)) * 7mm >= m.width / 2
              or calc.abs(point.at(1) - center.at(1)) * 7mm >= m.height / 2)
          }
        }
      }
    })
  }
}

#for t in (classic, minimal) {
  for size in (11pt, 18pt, 24pt) {
    typography(theme: t, text-size: size, context {
      let ner = span-scene(("Al", "Lovelace", "representations"), (span(0, 2, "PERSON"),))
      let columns = fit-columns(ner.nodes, ner.edges, (), 7mm, theme: t)
      let fit = fit-rows(columns.nodes, columns.edges, (), 7mm, theme: t)
      for n in fit.nodes.filter(n => n.at("auto-width", default: false)) {
        // Every token/BIO label retains its requested font: no shrink-to-fit.
        assert(measure(n.body).width <= n.size.at(0) * 7mm * 0.85 + 0.001pt)
        assert(measure(n.body).height <= n.size.at(1) * 7mm * 0.85 + 0.001pt)
      }
      for i in range(3) {
        let word = fit.nodes.find(n => n.id == "tokens/" + str(i))
        let bio = fit.nodes.find(n => n.id == "bio/" + str(i))
        assert.eq(word.size.at(0), bio.size.at(0))
        assert(bio.at.at(1) + bio.size.at(1) / 2 < word.at.at(1) - word.size.at(1) / 2)
      }
      let label = fit.nodes.find(n => n.id == "spans/0/label")
      let left = fit.nodes.find(n => n.id == "spans/0/lt")
      let right = fit.nodes.find(n => n.id == "spans/0/rt")
      assert(calc.abs(label.at.at(0) - (left.at.at(0) + right.at.at(0)) / 2) < 0.000001)
      let chars = tokenization-scene("We can't wait.", ("We", "ca", "n't", "wait", "."))
      let lanes = fit-label-rows(chars.nodes, 6mm).filter(n => "label-lanes" in n)
      for (i, label) in lanes.enumerate() {
        let a = measure(box(inset: 1.5pt, label.body))
        for other in lanes.slice(i + 1) {
          let b = measure(box(inset: 1.5pt, other.body))
          assert(calc.abs(label.at.at(0) - other.at.at(0)) * 6mm >= (a.width + b.width) / 2
            or calc.abs(label.at.at(1) - other.at.at(1)) * 6mm >= (a.height + b.height) / 2)
        }
      }
    })
  }
}

#let families = (
  tokenization-scene("We can't wait.", ("We", "ca", "n't", "wait", ".")),
  subword-scene(("unhappy", "cats"), (("un", "##happy"), ("cat", "##s"))),
  span-scene(("Ada", "Lovelace"), (span(0, 2, "PER"),)),
  dependency-scene(("She", "enjoys", "NLP"), (1, none, 1), ("nsubj", "root", "obj")),
  embedding-scene(("the", "cat", "sleeps"), ((1, 2), (3, 4), (5, 6)), "cat"),
  skip-gram-scene("cat", ("the", "sleeps"), embedding: (1, 2),
    output-weights: ((1, 0, -1), (0, 1, 1)), vocabulary: ("the", "cat", "sleeps")),
  cbow-scene(("the", "sleeps"), "cat"), lstm-scene(), lstm-scene(detail: "compact"),
  gru-scene(), multi-head-scene(heads: 2, model-size: 4), transformer-block-scene(),
  normalization-scene(((1, 3), (2, 2))), feed-forward-scene(gated: true),
  kv-cache-scene(("the", "cat")), autoregressive-scene(("the",), ("cat", "sat")),
)
#for t in (classic, minimal) {
  context {
    for part in families {
      let normal = measure(render(part, theme: t))
      assert.eq(measure(render(part, theme: t, blank: ("answers", "tokens", "parameters"))), normal)
      assert.eq(measure(render(part, theme: t, highlight: ("tokens/0", "reset-path", "attention"), dim: true)), normal)
    }
    for stage in ("gates", "candidate", "result") {
      assert.eq(measure(gru-cell(theme: t, stage: stage)), measure(gru-cell(theme: t)))
    }
    for stage in ("inputs", "attention", "cross-attention", "feed-forward", "result") {
      assert.eq(measure(transformer-block(theme: t, stage: stage)), measure(transformer-block(theme: t)))
    }
  }
}

#for t in (classic, minimal, custom) {
  typography(theme: t, context {
    let m = matrix-grid(((-123.456789, 0), (1, 200)), digits: 6)
    let mixed = combine(m, token-row(("long token label", "cat"), at: (0, 3)))
    for part in (mixed, attention-map-scene(((0, 0.25, 0.75),)),
      attention-matrix-scene(((1, 0), (0, 1)), ((1, 0), (0, 1)), ((2, 0), (0, 2)))) {
      let normal = measure(render(part, theme: t))
      assert.eq(measure(render(part, theme: t, blank: ("matrix", "answers", "weights"))), normal)
      assert.eq(measure(render(part, theme: t, highlight: "matrix/col/0", dim: true)), normal)
      let hidden = (..part, nodes: part.nodes.map(n => (..n, visible: false)),
        edges: part.edges.map(e => (..e, visible: false)))
      assert.eq(measure(render(hidden, theme: t)), normal)
    }
    for font in ("DejaVu Sans Mono", "New Computer Modern Math") {
      for size in (11pt, 18pt) {
        let options = (theme: t, font: font, text-size: size)
        let full = network((2, 2, 1), weights: (((-123.456, 2), (3, 4)), ((5, 6),)),
          biases: ((1, -2), (-0.5,)), ..options)
        assert.eq(measure(full), measure(network((2, 2, 1), weights: (((-123.456, 2), (3, 4)), ((5, 6),)),
          biases: ((1, -2), (-0.5,)), blank: ("weights", "layer"), ..options)))
        assert.eq(measure(full), measure(network((2, 2, 1), weights: (((-123.456, 2), (3, 4)), ((5, 6),)),
          biases: ((1, -2), (-0.5,)), highlight: "neuron/1/0", dim: true, ..options)))
      }
    }
    let bare = measure(network((2, 3, 1), theme: t))
    assert.eq(bare, measure(network((2, 3, 1), theme: t, show-labels: false)))
    assert.eq(bare, measure(network((2, 3, 1), theme: t, show-labels: true)))
    // Measure real glyphs, including sans math, for fitting and edge clearance.
    let fitted = fit-columns(m.nodes, (), (), 1cm)
    for n in fitted.nodes {
      assert(n.size.at(0) * 1cm >= measure(n.body).width + 2 * (measure(box(width: 0.75em)).width + 0.8pt) - 0.001pt)
    }
    let e = transition("a", "b", label-gap: 3pt)
    let body = $W_(123,45) = -123.456$
    let at = edge-label-at(e, (label: (0, 0)), body, 1cm)
    assert(at.at(1) * 1cm >= measure(box(inset: 1.5pt, body)).height / 2 + 3pt + 0.8pt)
  })
}

#context {
  assert.eq(measure((preset.network)((2, 2))), measure(network((2, 2), theme: minimal)))
  assert.eq(measure(network((2, 2))), measure(network((2, 2), theme: minimal)))
  for t in (classic, minimal) {
    let colors = (forget: rgb("875a91"), output: rgb("34785c"))
    assert.eq(measure(lstm-cell(theme: t, highlight: colors, dim: true)), measure(lstm-cell(theme: t)))
    assert.eq(measure(lstm-cell(theme: t, highlight: colors, blank: ("forget", "output"))), measure(lstm-cell(theme: t)))
    assert.eq(measure(network((2, 3, 1), theme: t, highlight: ("layer/1": purple, "layer/2": auto))),
      measure(network((2, 3, 1), theme: t)))
    assert.eq(measure(render(token-row(("the", "cat")), theme: t, highlight: (:), dim: true)),
      measure(render(token-row(("the", "cat")), theme: t)))
  }
  assert.eq(measure((preset.network)((2, 2), theme: classic)), measure(network((2, 2), theme: classic)))
  set text(font: "DejaVu Sans Mono", size: 15pt)
  context {
    let inherited = theme(base: minimal, global: (font: none, math-font: none, text-size: none))
    assert.eq(measure(render(token-row(("long", "labels")), theme: inherited)),
      measure(render(token-row(("long", "labels")), theme: minimal,
        font: "DejaVu Sans Mono", math-font: none, text-size: 15pt)))
    let captions = ([Long input feature description], [Long hidden representation], [Long prediction description])
    assert(measure(network((2, 3, 1), theme: minimal, layer-labels: captions)).width >
      measure(network((2, 3, 1), theme: minimal, layer-labels: captions, gap: (4, 2.3))).width)
  }
}

// Dense weights in both mathematical alphabets must still avoid each other.
#for t in (classic, minimal) {
  typography(theme: t, context {
    let nodes = (node("a0", [], at: (0, 0)), node("a1", [], at: (0, 2.3)),
      node("b0", [], at: (6, 0)), node("b1", [], at: (6, 2.3)))
    let edges = (transition("a0", "b0", body: $-12.345$), transition("a1", "b0", body: $1.234$),
      transition("a0", "b1", body: $-2.345$), transition("a1", "b1", body: $3.456$))
    let plan = layout-weights(nodes, edges, inline: true)
    assert(plan.complete)
    for (i, label) in plan.labels.enumerate() {
      assert(not plan.labels.slice(i + 1).any(other => overlaps(label, other)))
    }
  })
}
Theme resolution, typography, and stable teaching layouts passed.
