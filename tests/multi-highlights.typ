#import "../lib.typ": *
#set page(width: auto, height: auto, margin: 8pt, fill: none)
#let t = sys.inputs.at("theme", default: "minimal")
#render(matrix-grid(((1, 2, 3), (4, 5, 6), (7, 8, 9))), theme: t,
  highlight: ("matrix/row/0": rgb("875a91"), "matrix/row/1": rgb("34785c")))
