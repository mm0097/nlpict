#import "../lib.typ": *
#let near(a, b) = assert(calc.abs(a - b) < 0.000000001)

#let scalar = gru-data((1,), (0.5,), ((1, -1, 2),), ((0.5, 1, -1),),
  input-bias: (0, 0, 0.1), hidden-bias: (0, 0, 0.2))
#near(scalar.reset.first(), 1 / (1 + calc.exp(-1.25)))
#near(scalar.update.first(), 1 / (1 + calc.exp(0.5)))
#near(scalar.candidate.first(), calc.tanh(2.1 - 0.3 / (1 + calc.exp(-1.25))))
#near(scalar.result.first(), scalar.update.first() * 0.5 + (1 - scalar.update.first()) * scalar.candidate.first())
#assert.eq(scalar.input-affine, (1, -1, 2.1))
#near(scalar.hidden-affine.at(2), -0.3)

// A non-diagonal recurrent transform and nonzero recurrent bias distinguish
// PyTorch reset-after from multiplying the hidden state by r before projection.
#let multi = gru-data((0,), (1, 2), ((0, 0, 0, 0, 0, 0),),
  ((0, 0, 0, 0, 1, 3), (0, 0, 0, 0, 2, 4)),
  input-bias: (calc.ln(0.25), calc.ln(4), 0, 0, 0.1, -0.2),
  hidden-bias: (0, 0, 0, 0, 0.5, -0.5))
#near(multi.reset.at(0), 0.2)
#near(multi.reset.at(1), 0.8)
#assert.eq(multi.update, (0.5, 0.5))
#near(multi.candidate.at(0), calc.tanh(1.2))
#near(multi.candidate.at(1), calc.tanh(8.2))
#near(multi.result.at(0), 0.5 + 0.5 * calc.tanh(1.2))
#near(multi.result.at(1), 1 + 0.5 * calc.tanh(8.2))
#let zeros = ((0, 0, 0, 0, 0, 0), (0, 0, 0, 0, 0, 0))
#let extreme = gru-data((0,), (2, -2), (zeros.first(),), zeros,
  input-bias: (1000, -1000, 1000, -1000, 0, 0))
#assert.eq(extreme.reset, (1, 0))
#assert.eq(extreme.update, (1, 0))
#assert.eq(extreme.result, (2, 0))

#set page(width: auto, height: auto)
#context {
  for data in (none, scalar, multi) {
    let full = gru-scene(data: data)
    let size = measure(render(full))
    for stage in ("gates", "candidate", "result") {
      let part = gru-scene(data: data, stage: stage)
      assert.eq(part.nodes.map(n => (n.id, n.at, n.size)), full.nodes.map(n => (n.id, n.at, n.size)))
      let revealed = measure(render(part))
      assert.eq(size.width, revealed.width)
      assert.eq(size.height, revealed.height)
    }
    for variant in (render(full, highlight: "reset-path", dim: true), render(full, blank: "answers")) {
      let altered = measure(variant)
      assert.eq(size.width, altered.width)
      assert.eq(size.height, altered.height)
    }
    let gates = gru-scene(data: data, stage: "gates")
    assert(gates.nodes.filter(n => n.id == "candidate").all(n => not n.visible))
    assert(gates.nodes.filter(n => n.id == "update").all(n => n.visible))
  }
  let original = measure(gru-calculation((1,), (0.5,), ((1, -1, 2),), ((0.5, 1, -1),)))
  let exercise = measure(gru-calculation((1,), (0.5,), ((1, -1, 2),), ((0.5, 1, -1),), blank: "answers"))
  assert.eq(original.width, exercise.width)
  assert.eq(original.height, exercise.height)
  [GRU equations, gate saturation, reset placement, and teaching layouts passed.]
}
