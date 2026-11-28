#import "../src/core.typ": node, transition, edge-geometry, add, sub
#import "../src/weight-labels.typ": layout-weights, overlaps
#set page(width: auto, height: auto)

#context {
  set text(font: "New Computer Modern Math", size: 11pt)
  show math.equation: set text(font: "New Computer Modern Math")
  for (layers, inline) in (((2, 2, 1), true), ((4, 5, 4, 2), true), ((4, 5, 4, 2), false)) {
    let nodes = ()
    let edges = ()
    let id(l, i) = "l" + str(l) + "n" + str(i)
    for (l, count) in layers.enumerate() {
      for i in range(count) {
        nodes.push(node(id(l, i), [], at: (l * 4, ((count - 1) / 2 - i) * 2.3), size: (1.6, 1.6)))
        if l > 0 {
          for j in range(layers.at(l - 1)) {
            let w = calc.pow(-1, i + j) * (l * 100 + (i + 1) * 10 + j + 1) / 100
            edges.push(transition(id(l - 1, j), id(l, i), body: $#w$, label-position: 0.35))
          }
        }
      }
    }
    let layout = layout-weights(nodes, edges, inline: inline)
    for attempt in range(6) {
      if layout.complete { break }
      nodes = nodes.map(n => (..n, at: (n.at.at(0) * 1.25, n.at.at(1))))
      layout = layout-weights(nodes, edges, inline: inline)
    }
    assert(layout.complete, message: "Weight placement ran out of room")
    assert.eq(layout.labels.len(), edges.len())
    for (i, label) in layout.labels.enumerate() {
      for other in layout.labels.slice(i + 1) {
        assert(not overlaps(label, other), message: "Weight labels overlap")
      }
      assert(not nodes.any(n => overlaps(label, (at: n.at, size: n.size), padding: 0.08)),
        message: "Weight label overlaps a neuron")
    }
    if inline {
      let lookup = nodes.map(n => (n.id, n)).to-dict()
      for e in layout.edges {
        assert.eq(e.label-offset, (0, 0))
        let g = edge-geometry(lookup.at(e.from), lookup.at(e.to), e)
        let delta = sub(g.points.last(), g.points.first())
        let relative = sub(g.label, g.points.first())
        assert(calc.abs(delta.at(0) * relative.at(1) - delta.at(1) * relative.at(0)) < 0.000001,
          message: "Inline weight is not on its edge")
      }
    }
  }
  [Weight layout checks passed.]
}
