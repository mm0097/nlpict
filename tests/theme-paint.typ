#import "../lib.typ": *
#let selected = sys.inputs.at("theme", default: none)
#let style = if selected == none { (:) } else { (theme: selected) }
#set page(width: auto, height: auto, margin: 8pt, fill: none)
#network((2, 2, 1), ..style,
  weights: (((-1.25, 2), (3, 0.5)), ((2, -1),)),
  biases: ((1, -2), (0.5,)), layer-labels: ([Input], [Hidden], [Output]))
#v(8pt)
#network((2, 2, 1), ..style,
  highlight: "neuron/1/0", dim: true)
#v(8pt)
#diagram((
  state("q0", body: $q_0$, initial: true),
  state("q1", body: $q_1$, at: (3.6, 0), accepting: true),
), edges: (transition("q0", "q1", body: $a$), transition("q1", "q1", body: $b$)), ..style)
