#import "../src/core.typ": *
#let close(a, b) = assert(calc.abs(a - b) < 0.000001)
#let a = node("a", [A], at: (-2, -1), size: (2, 2))
#let b = node("b", [B], at: (4, 3), size: (2, 2))
#let p = boundary(a, (3, 4))
#close(p.at(0), -1.4)
#close(p.at(1), -0.2)
#let r = node("r", [R], shape: "rect", size: (4, 2))
#assert.eq(boundary(r, (0, 1)), (0, 1))
#assert.eq(boundary(r, (1, 0)), (2, 0))
#assert.eq(boundary(r, (1, 1)), (1, 1))
#let g = edge-geometry(a, b, transition("a", "b"))
#close(norm(sub(g.points.first(), a.at)), 1)
#close(norm(sub(g.points.last(), b.at)), 1)
#let forward = edge-geometry(a, b, transition("a", "b", bend: 1))
#let backward = edge-geometry(a, b, transition("a", "b", bend: -1))
#assert(forward.label != backward.label)
#for direction in ("north", "south", "east", "west") {
  let g = edge-geometry(a, a, transition("a", "a", loop: direction))
  close(norm(sub(g.points.at(0), a.at)), 1)
  close(norm(sub(g.points.at(1), a.at)), 1)
  assert(g.points.at(0) != g.points.at(1))
}
#assert.eq(cubic-point((0, 0), (3, 0), (1, 2), (2, 2), 0.5), (1.5, 1.5))
Geometry checks passed.
#context {
  for size in (11pt, 18pt, 24pt) {
    set text(size: size, font: "New Computer Modern Math")
    context {
      let body = $c_12$
      let edge = transition("a", "b", body: body, via: ((0.6, 1), (2.6, 1)),
        label-offset: (0, 0.18), label-gap: 3pt)
      let geometry = (label: (1.6, 1),)
      for unit in (5mm, 1cm, 2cm) {
        let at = edge-label-at(edge, geometry, body, unit)
        let bounds = measure(box(inset: 1.5pt, body))
        assert((at.at(1) - 1) * unit - bounds.height / 2 >= 3pt + 0.8pt - 0.001pt)
      }
    }
  }
}
