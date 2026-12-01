#import "../lib.typ": *
#import "../src/core.typ": matches, edge-geometry, edge-label-at, fit-columns
#let near(a, b, tolerance: 0.0000001) = assert(calc.abs(a - b) < tolerance)
#let matrix-near(a, b) = {
  assert.eq(a.len(), b.len())
  for (left, right) in a.zip(b) {
    assert.eq(left.len(), right.len())
    for (x, y) in left.zip(right) { near(x, y) }
  }
}
#let identity = ((1, 0), (0, 1))
#let zero = ((0, 0), (0, 0))

#assert.eq(mask-data(3), ((false, true, true), (false, false, true), (false, false, false)))
#assert.eq(mask-data(3, kind: "padding", valid-length: 2), ((false, false, true),) * 3)
#assert.eq(mask-data(3, kind: "prefix", prefix-length: 2), ((false, false, true), (false, false, true), (false, false, false)))
#let full = attention-matrix-data(identity, identity, ((2, 0), (0, 2)))
#let probability = calc.exp(1 / calc.sqrt(2)) / (1 + calc.exp(1 / calc.sqrt(2)))
#matrix-near(full.weights, ((probability, 1 - probability), (1 - probability, probability)))
#let causal = attention-matrix-data(identity, identity, ((2, 0), (0, 2)), causal: true)
#assert.eq(causal.weights.first(), (1, 0))
#assert.eq(causal.result.first(), (2, 0))
#let rectangular = attention-matrix-data(((0, 0),), ((1, 0), (0, 1), (1, 1)), ((3,), (6,), (9,)))
#matrix-near(rectangular.result, ((6,),))
#let padding = attention-matrix-data(identity, identity, ((2,), (8,)), key-mask: (1,))
#assert.eq(padding.result, ((2,), (2,)))
#let explicit = attention-matrix-data(identity, identity, ((2,), (8,)), mask: ((true, false), (false, true)))
#assert.eq(explicit.result, ((8,), (2,)))

// Two heads with uniform attention and different value projections. The
// non-identity output matrix detects head order and row-vector orientation.
#let head0 = (wq: ((0,), (0,)), wk: ((1,), (0,)), wv: ((1,), (0,)))
#let head1 = (wq: ((0,), (0,)), wk: ((0,), (1,)), wv: ((0,), (2,)))
#let heads = (head0, head1)
#let multi = multi-head-data(((1, 2), (3, 4)), heads, ((1, 2), (3, 4)))
#matrix-near(multi.concatenated, ((2, 6), (2, 6)))
#matrix-near(multi.result, ((20, 28), (20, 28)))
#let cross = multi-head-data(((9, 9),), heads, identity, memory: ((1, 2), (3, 4), (5, 6)))
#matrix-near(cross.result, ((3, 8),))

#assert.eq(positional-data(1, 5).result, ((0.0, 1.0, 0.0, 1.0, 0.0),))
#let positions = positional-data(2, 4, offset: 2)
#near(positions.result.first().at(2), calc.sin(0.02))
#let rotated = rotary-data(((1, 2, 3, 4),), positions: (1,))
#near(rotated.result.first().map(x => x * x).sum(), 30)
#let q = (1, 2)
#let k = (3, 4)
#let rq = rotary-data((q,), positions: (2,)).result.first()
#let rk = rotary-data((k,), positions: (5,)).result.first()
#let relative = rotary-data((k,), positions: (3,)).result.first()
#near(rq.zip(rk).map(((a, b)) => a * b).sum(), q.zip(relative).map(((a, b)) => a * b).sum())
#assert.eq(rotary-data(((1, 2, 3, 4),), positions: (0,), pairing: "halves").result, ((1, 2, 3, 4),))
#let halves = rotary-data(((1, 2, 3, 4),), positions: (1,), pairing: "halves")
#near(halves.result.first().first(), calc.cos(1) - 3 * calc.sin(1))

#let norm = normalization-data(((1, 3), (4, 4)), gain: (2, 3), bias: (1, -1), epsilon: 0.01)
#assert.eq(norm.means, (2, 4))
#assert.eq(norm.variances, (1, 0))
#matrix-near(norm.result, ((1 - 2 / calc.sqrt(1.01), -1 + 3 / calc.sqrt(1.01)), (1, -1)))
#let rms = normalization-data(((1, 3),), kind: "rms", epsilon: 0.01)
#near(rms.variances.first(), 5)
#matrix-near(rms.result, ((1 / calc.sqrt(5.01), 3 / calc.sqrt(5.01)),))
#let ff = feed-forward-data(((1, -2),), ((1, 2, -1), (0, 1, 1)), ((1, 0), (0, 1), (1, 1)), b1: (0, 1, 2), b2: (2, -1))
#assert.eq(ff.projected, ((1, 1, -1),))
#assert.eq(ff.hidden, ((1, 1, 0),))
#assert.eq(ff.result, ((3, 0),))
#let gated = feed-forward-data(((1, 2),), identity, identity, activation: "silu", gate-weights: zero)
#assert.eq(gated.result, ((0.0, 0.0),))
#near(feed-forward-data(((0,),), ((1,),), ((1,),), activation: "gelu").result.first().first(), 0)
#let saturated = feed-forward-data(((1000, -1000),), identity, identity, activation: "silu")
#near(saturated.result.first().first(), 1000)
#near(saturated.result.first().last(), 0)
#assert.eq(residual-data(((1, 2),), ((3, -2),)).result, ((4, 0),))

#let zero-head = (wq: identity, wk: identity, wv: zero)
#let pre = transformer-block-data(((1, 3),), (zero-head,), identity, zero, zero, norm: "pre")
#assert.eq(pre.result, ((1, 3),))
#let post = transformer-block-data(((1, 3),), (zero-head,), identity, zero, zero, norm: "post")
#near(post.result.first().sum(), 0)
#assert(post.result.first().first() < -0.99 and post.result.first().last() > 0.99)
#let decoder = transformer-block-data(((1, 3),), (zero-head,), identity, zero, zero,
  norm: "pre", memory: ((2, 4), (6, 8)), cross-heads: heads, cross-output-weights: identity)
#matrix-near(decoder.cross-attention.update.result, ((4, 12),))
#matrix-near(decoder.result, ((5, 15),))
#let language = language-model-data((1,), ((1000, -1000),), target: 1)
#near(language.loss, 2000)
#assert.eq(language.probabilities, (1, 0))
#assert.eq(language.prediction, 0)
#assert.eq(teacher-forcing-scene(("cat", "sat", "<eos>")).data.inputs, ("<bos>", "cat", "sat"))
#assert.eq(kv-cache-scene(("the", "cat"), kv-heads: 2, head-size: 4).data.cache-shape, (2, 3, 4))
#assert.eq(kv-cache-scene(("the", "cat"), phase: "prefill", kv-heads: 2, head-size: 4).data.cache-shape, (2, 2, 4))
#let worksheet = transformer-block-calculation-scene(identity, heads, identity, identity, identity)
#assert("answers" not in worksheet.nodes.find(n => n.id == "attention/inputs/row/0/col/0").tags)
#assert("answers" in worksheet.nodes.find(n => n.id == "feed-forward/inputs/row/0/col/0").tags)
#let norm-worksheet = normalization-scene(identity)
#assert("answers" in norm-worksheet.nodes.find(n => n.id == "mean/row/0/col/0").tags)
#assert("answers" in norm-worksheet.nodes.find(n => n.id == "variance/row/0/col/0").tags)

#set page(width: auto, height: auto)
#context {
  // Concatenation arrows touch whole-matrix borders even after unequal numeric
  // columns grow. Their first segment exits horizontally before turning down.
  let wide = (wq: identity, wk: identity, wv: ((1000, 0), (0, -0.00001)))
  for part in (
    multi-head-calculation-scene(identity, heads, identity),
    multi-head-calculation-scene(identity, (wide, wide), ((1,), (0,), (0,), (1,)), digits: 5),
  ) {
    for unit in (7mm, 1cm) {
      let fitted = fit-columns(part.nodes, part.edges, part.enclosures, unit)
      let width = part.data.heads.first().result.first().len()
      for h in range(part.data.heads.len()) {
        let prefix = "head/" + str(h)
        let edge = fitted.edges.find(e => e.from == prefix + "/out")
        let from = fitted.nodes.find(n => n.id == edge.from)
        let to = fitted.nodes.find(n => n.id == edge.to)
        let source = fitted.nodes.filter(n => n.id.starts-with(prefix + "/row/"))
        let target = fitted.nodes.filter(n => n.id.starts-with("concat/row/")
          and h * width <= int(n.id.split("/").last())
          and int(n.id.split("/").last()) < (h + 1) * width)
        let left = calc.min(..target.map(n => n.at.at(0) - n.size.at(0) / 2))
        let right = calc.max(..target.map(n => n.at.at(0) + n.size.at(0) / 2))
        near(from.at.at(0), calc.max(..source.map(n => n.at.at(0) + n.size.at(0) / 2)))
        near(to.at.at(0), (left + right) / 2)
        near(to.at.at(1), calc.max(..target.map(n => n.at.at(1) + n.size.at(1) / 2)))
        let geometry = edge-geometry(from, to, edge)
        assert.eq(geometry.points.first(), from.at)
        assert.eq(geometry.points.last(), to.at)
        near(geometry.points.at(1).at(1), from.at.at(1))
        assert(geometry.points.at(1).at(0) > from.at.at(0))
      }
    }
  }
  let stable(part) = {
    let baseline = measure(render(part))
    for variant in (render(part, highlight: "answers", dim: true), render(part, blank: "answers")) {
      assert.eq(measure(variant), baseline)
    }
  }
  for part in (
    attention-matrix-scene(identity, identity, identity, causal: true),
    attention-matrix-scene(identity, identity, identity, scale: 1),
    attention-map-scene(causal.weights, mask: causal.mask),
    multi-head-calculation-scene(((1, 2), (3, 4)), heads, identity),
    positional-encoding-scene(("the", "cat"), dimensions: 2, embeddings: identity),
    rotary-encoding-scene(identity), normalization-scene(identity),
    normalization-scene(identity, kind: "rms"),
    feed-forward-calculation-scene(identity, identity, identity, activation: "silu", gate-weights: identity),
    language-model-scene((1, 0), identity, ("yes", "no"), target: "yes"),
    transformer-block-calculation-scene(identity, heads, identity, identity, identity),
  ) { stable(part) }
  assert.eq(measure(attention-map(causal.weights, show-values: true)), measure(attention-map(causal.weights, show-values: false)))
  let complete = attention-matrix-scene(identity, identity, identity, causal: true)
  for stage in ("inputs", "scores", "weights", "result") {
    assert.eq(measure(render(attention-matrix-scene(identity, identity, identity, causal: true, stage: stage))), measure(render(complete)))
  }
  for stage in ("inputs", "heads", "concat", "result") {
    assert.eq(measure(render(multi-head-scene(heads: 4, kv-heads: 2, model-size: 8, stage: stage))),
      measure(render(multi-head-scene(heads: 4, kv-heads: 2, model-size: 8))))
  }
  for kind in ("encoder", "decoder", "decoder-only") {
    for stage in ("inputs", "attention", "cross-attention", "feed-forward", "result") {
      assert.eq(measure(render(transformer-block-scene(kind: kind, stage: stage))), measure(render(transformer-block-scene(kind: kind))))
    }
  }
  for part in (transformer-scene(), transformer-scene(kind: "encoder-only"),
    transformer-scene(kind: "decoder-only", norm: "pre", position: "rotary"),
    attention-mask-scene(3, kind: "prefix", prefix-length: 2),
    feed-forward-scene(gated: true, activation: "silu"), residual-scene(),
    teacher-forcing-scene(("the", "cat", "<eos>")), autoregressive-scene(("the",), ("cat", "sat")),
    kv-cache-scene(("the", "cat")), kv-cache-scene(("the", "cat"), phase: "prefill")) {
    assert(measure(render(part)).width > 0pt)
  }
  // Each LSTM gate-output label clears both connected shapes, without a fill.
  let part = lstm-scene()
  for edge in part.edges.filter(e => e.body != none) {
    let from = part.nodes.find(n => n.id == edge.from)
    let to = part.nodes.find(n => n.id == edge.to)
    let geometry = edge-geometry(from, to, edge)
    let at = edge-label-at(edge, geometry, edge.body, 1cm)
    let size = measure(box(inset: 1.5pt, edge.body))
    for shape in (from, to) {
      assert(calc.abs(at.at(0) - shape.at.at(0)) > shape.size.at(0) / 2 + size.width / 2cm
        or calc.abs(at.at(1) - shape.at.at(1)) > shape.size.at(1) / 2 + size.height / 2cm)
    }
  }
  [Transformer calculations, masks, rotary invariants, stable teaching layouts and LSTM clearance passed.]
}
