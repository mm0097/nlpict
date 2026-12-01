#import "../lib.typ": *
#let t = sys.inputs.at("theme", default: "classic")
#set page(width: auto, height: auto, margin: 8pt, fill: none)
#render(token-row(("the", "cat", "sleeps")), theme: t)
#v(8pt)
#render(matrix-grid(((1, 0, -1), (0, 1, 1)), column-labels: ("the", "cat", "sleeps")), theme: t)
#v(8pt)
#attention-map(((0, 0.5, 1), (0.25, 0, 0.75)), mask: ((true, false, false), (false, true, false)),
  theme: t, highlight: "query/0", dim: true)
#v(8pt)
#lstm-cell(theme: t, unit: 5mm, highlight: "forget", dim: true)
#v(8pt)
#transformer-block(theme: t, unit: 4mm, highlight: "normalization")
