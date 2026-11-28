#import "../lib.typ": *
#let near(a, b) = assert(calc.abs(a - b) < 0.0000001)

// Distinct, non-symmetric matrices catch accidentally transposed projections.
#let x = ((1, 2), (3, 4))
#let wq = ((1, 0), (0, 1))
#let wk = ((1, 2), (3, 4))
#let wv = ((1, 0, 2), (0, 1, 1))
#let projected = qkv-data(x, wq, wk, wv)
#assert.eq(projected.queries, x)
#assert.eq(projected.keys, ((7, 10), (15, 22)))
#assert.eq(projected.values, ((1, 2, 4), (3, 4, 10)))
#assert.eq(projected.key-dimensions, 2)
#assert.eq(projected.value-dimensions, 3)

#let output = ((1, 0, -1), (0, 1, 1))
#let mean = cbow-data(((1, 0), (0, 2)), output-weights: output)
#assert.eq(mean.hidden, (0.5, 1))
#assert.eq(mean.logits, (0.5, 1, 0.5))
#near(mean.probabilities.at(1), calc.exp(1) / (2 * calc.exp(0.5) + calc.exp(1)))
#near(mean.probabilities.sum(), 1)
#assert.eq(cbow-data(((1, 0), (0, 2)), pooling: "sum").hidden, (1, 2))
#assert.eq(cbow-data(((1, 2), (1, 2))).hidden, (1, 2))
#let skip = skip-gram-data((1, 2), output-weights: output)
#assert.eq(skip.hidden, (1, 2))
#assert.eq(skip.logits, (1, 2, 1))
#near(skip.probabilities.at(0), calc.exp(1) / (2 * calc.exp(1) + calc.exp(2)))
#near(skip.probabilities.sum(), 1)

#let repeated = skip-gram-scene("cat", ("the", "the"), embedding: (1, 2),
  vocabulary: ("the", "cat", "sleeps"), output-weights: output)
#assert.eq(repeated.nodes.filter(n => n.id == "decoder").len(), 1)
#assert.eq(repeated.nodes.filter(n => n.id == "probabilities/0").len(), 1)
#assert.eq(repeated.edges.filter(e => e.id.starts-with("pair/")).map(e => e.from), ("probabilities/0", "probabilities/0"))
#assert.eq(cbow-scene(("the", "sleeps"), "cat").data, none)
#assert.eq(skip-gram-scene("cat", ("the", "sleeps")).data, none)

#let inputs = ((1, 0), (0, 1), (1, 1))
#let qweights = ((1, 1), (0, 1))
#let kweights = ((1, 0), (1, 1))
#let vweights = ((1, 0), (0, 2))
#let calculated = attention-calculation-scene(inputs, qweights, kweights, vweights, query-index: 2, key-index: 1)
#assert.eq(calculated.data.projections.queries.at(2), (1, 2))
#near(calculated.data.scores.at(1), 3 / calc.sqrt(2))
#let exp-scores = (1, 3, 4).map(s => calc.exp(s / calc.sqrt(2)))
#let total = exp-scores.sum()
#near(calculated.data.weights.at(1), exp-scores.at(1) / total)
#near(calculated.data.result.at(0), (exp-scores.at(0) + exp-scores.at(2)) / total)
#near(calculated.data.result.at(1), 2 * (exp-scores.at(1) + exp-scores.at(2)) / total)
#let masked = attention-calculation-scene(inputs, qweights, kweights, vweights, query-index: 2, key-index: 2, mask: (2,))
#assert.eq(masked.data.weights.at(2), 0)
#assert.eq(masked.data.contributions.at(2), (0, 0))

#set page(width: auto, height: auto)
#context {
  for part in (
    cbow-scene(("the", "sleeps"), "cat", embeddings: ((1, 0), (0, 2)),
      vocabulary: ("the", "cat", "sleeps"), output-weights: output),
    repeated,
    qkv-scene(x, wq, wk, wv, cell: ("V", 1, 2)),
    calculated,
  ) {
    let size = measure(render(part))
    let exercise = measure(render(part, blank: ("hidden/entry", "probabilities/entry", "Q/row", "K/row", "V/row", "calculation", "result/entry")))
    let highlight = measure(render(part, highlight: ("inputs", "hidden", "calculation"), dim: true))
    assert.eq(size.width, exercise.width)
    assert.eq(size.height, exercise.height)
    assert.eq(size.width, highlight.width)
    assert.eq(size.height, highlight.height)
  }
  // Arithmetic must stay in one math expression rather than nested display blocks.
  let projections = qkv-scene(inputs, qweights, kweights, vweights, cell: ("Q", 2, 1))
  for n in projections.nodes.filter(n => n.id == "calculation/Q") {
    assert(measure(n.body).height < 1cm)
  }
  for n in calculated.nodes.filter(n => n.id.starts-with("calculation/")) {
    assert(measure(n.body).height < 1cm)
  }
  [Word2Vec, Q/K/V, hand calculations, and exercise layouts passed.]
}
