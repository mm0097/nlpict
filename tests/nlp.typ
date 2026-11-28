#import "../lib.typ": *
#import "../src/core.typ": matches, fit-columns
#let near(a, b) = assert(calc.abs(a - b) < 0.0000001)

#let vocab = ("the", "cat", "sleeps")
#let embeddings = ((1, 2), (3, 4), (5, 6))
#let lookup = embedding-data(vocab, embeddings, "cat")
#assert.eq(lookup.index, 1)
#assert.eq(lookup.one-hot, (0, 1, 0))
#assert.eq(lookup.result, (3, 4))

#let q = (1, 0)
#let keys = ((1, 0), (0, 1), (1, 1))
#let values = ((2, 0), (0, 2), (2, 2))
#let data = attention-data(q, keys, values, scale: 1)
#let p = calc.exp(1) / (2 * calc.exp(1) + 1)
#near(data.weights.at(0), p)
#near(data.weights.at(1), 1 - 2 * p)
#near(data.weights.at(2), p)
#near(data.weights.sum(), 1)
#near(data.result.at(0), 4 * p)
#near(data.result.at(1), 2 * (1 - p))
#let scaled = attention-data(q, keys, values)
#near(scaled.scores.at(0), 1 / calc.sqrt(2))
#let masked = attention-data(q, keys, values, mask: (2,), scale: 1)
#assert.eq(masked.scores.at(2), -calc.inf)
#assert.eq(masked.weights.at(2), 0)
#assert.eq(masked.contributions.at(2), (0, 0))
#near(masked.weights.at(0), calc.exp(1) / (calc.exp(1) + 1))
#near(masked.weights.sum(), 1)
#let large = attention-data((1,), ((1001,), (1000,)), ((1,), (0,)), scale: 1)
#near(large.weights.at(0), calc.exp(1) / (calc.exp(1) + 1))
#let extreme = attention-data((1,), ((1000,), (-1000,)), ((1,), (0,)), scale: 1)
#assert.eq(extreme.weights, (1, 0))
#let different-dimensions = attention-data((0, 0), ((1, 0), (0, 1)), ((1, 2, 3), (4, 5, 6)))
#assert.eq(different-dimensions.result, (2.5, 3.5, 4.5))

#let matrix = matrix-grid(((1, 2), (3, 4)), id: "M", row-gap: 0.3)
#assert.eq(matrix.nodes.len(), 4)
#assert.eq(matrix.nodes.at(0).id, "M/row/0/col/0")
#assert(matches(matrix.nodes.at(3).id, matrix.nodes.at(3).tags, ("M/col/1",)))
#assert(not matches(matrix.nodes.at(2).id, matrix.nodes.at(2).tags, ("M/col/1",)))
#let vec = vector((1, 2, 3), id: "v", orientation: "row", label: $v$)
#assert.eq(vec.nodes.slice(0, 3).map(n => n.id), ("v/0", "v/1", "v/2"))
#assert(matches(vec.nodes.at(1).id, vec.nodes.at(1).tags, ("v/entry",)))

#set page(width: auto, height: auto)
#context {
  // Signed decimals grow columns at the actual font size. Other rows align,
  // neighbouring blocks retain their gap, and routed edges follow the columns.
  set text(font: "New Computer Modern Math", size: 11pt)
  let wide = matrix-grid(((1, -0.3), (2, -123.456789)), digits: 6)
  let wire = transition("matrix/row/0/col/1", "end", via: ((2.3, -1.6),))
  let source = (..wide.nodes, node("end", $z$, at: (3, -0.325)))
  for unit in (1cm, 8mm) {
    let fitted = fit-columns(source, (wire,), (), unit)
    let cells = fitted.nodes.slice(0, 4)
    for n in cells {
      assert(n.size.at(0) * unit >= measure(n.body).width + 2 * (0.75 * 11pt + 0.8pt) - 0.001pt)
    }
    near(cells.at(1).size.at(0), cells.at(3).size.at(0))
    assert(cells.at(1).size.at(0) > cells.at(0).size.at(0))
    near(cells.at(0).at.at(0) + cells.at(0).size.at(0) / 2,
      cells.at(1).at.at(0) - cells.at(1).size.at(0) / 2)
    let right = cells.at(1).at.at(0) + cells.at(1).size.at(0) / 2
    near(fitted.nodes.last().at.at(0) - right, 3 - 1.8)
    near(fitted.edges.first().via.first().at(0) - right, 2.3 - 1.8)
  }
  let narrow = matrix-grid(((1, 2), (2, 3)))
  assert(measure(render(wide)).width > measure(render(narrow)).width)
  assert(measure(render(vector((-0.123456, 0.2), digits: 6))).width
    > measure(render(vector((-0.123456, 0.2), digits: 1))).width)
  let usual-width = fit-columns(wide.nodes, (), (), 1cm).nodes.at(1).size.at(0)
  {
    set text(size: 18pt)
    context {
      let larger = fit-columns(wide.nodes, (), (), 1cm).nodes.at(1)
      assert(larger.size.at(0) > usual-width)
      assert(larger.size.at(0) * 1cm >= measure(larger.body).width + 2 * (0.75 * 18pt + 0.8pt) - 0.001pt)
    }
  }
  let fixed = matrix-grid(((-123.456789,),), digits: 6, auto-width: false)
  assert.eq(fit-columns(fixed.nodes, (), (), 1cm).nodes.first().size, (0.9, 0.65))
  let wide-size = measure(render(wide))
  assert(measure(render(wide, cell-padding: 1em)).width > wide-size.width)
  assert(measure(render(wide, cell-padding: 2pt)).width < wide-size.width)
  for variant in (render(wide, blank: "matrix"), render(wide, highlight: "matrix/col/1", dim: true)) {
    assert.eq(measure(variant), wide-size)
  }
  let normal = measure(render(matrix))
  for variant in (render(matrix, highlight: "M/row/1", dim: true),
    render(matrix, blank: "M/row/1"), render(matrix, highlight: "M/col/0")) {
    let size = measure(variant)
    assert.eq(size.width, normal.width)
    assert.eq(size.height, normal.height)
  }
  let complete = attention-scene(q, keys, values)
  let baseline = measure(render(complete))
  for stage in ("inputs", "scores", "weights", "result") {
    let part = attention-scene(q, keys, values, stage: stage)
    assert.eq(part.nodes.map(n => (n.id, n.at, n.size)), complete.nodes.map(n => (n.id, n.at, n.size)))
    let size = measure(render(part))
    assert.eq(size.width, baseline.width)
    assert.eq(size.height, baseline.height)
  }
  let input-scene = attention-scene(q, keys, values, stage: "inputs")
  assert(input-scene.nodes.filter(n => n.id == "scores/0").all(n => not n.visible))
  assert(input-scene.nodes.filter(n => n.id == "query/0").all(n => n.visible))
  let selected = complete.nodes.filter(n => matches(n.id, n.tags, ("item/1",)))
  assert(selected.any(n => n.id == "scores/1"))
  assert(selected.any(n => n.id == "values/row/1/col/0"))
  assert(not selected.any(n => n.id.starts-with("query/") or n.id.starts-with("result/")))
  let embedding = embedding-scene(vocab, embeddings, "cat")
  let solution = measure(render(embedding))
  let exercise = measure(render(embedding, blank: "result/entry"))
  assert.eq(solution.width, exercise.width)
  assert.eq(solution.height, exercise.height)
  [NLP calculations, selectors, and stable layout checks passed.]
}
