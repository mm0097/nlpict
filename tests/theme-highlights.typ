#import "../lib.typ": *
#set page(width: auto, height: auto, margin: 8pt, fill: none)
#let drawing = themed(theme(global: (highlight-color: rgb("875a91"))))
#let network = drawing.network
#network((1, 1), highlight: "layer/1")
#network((1, 1), highlight: "layer/1", highlight-color: rgb("34785c"))
#let surfaces = theme(global: (highlight-color: rgb("875a91"), highlight-fill: rgb("fff1cc")),
  components: (neuron: (highlight-fill: rgb("efcecb")),))
#diagram((
  node("global", [], at: (0, 0), shape: "rect", fill: white),
  node("role", [], at: (2, 0), role: "neuron"),
  state("transparent", body: [], at: (4, 0)),
), highlight: ("global", "role", "transparent"), theme: surfaces)
#diagram((node("absent", [], role: "neuron"),), highlight: "absent",
  theme: theme(global: (highlight-fill: none)))
#diagram((node("classic", [], role: "neuron"),), highlight: "classic",
  theme: classic, highlight-color: rgb("875a91"))
#attention-map(((0, 1),), show-values: false, highlight: "query/0",
  highlight-color: rgb("875a91"))
#network((1, 1), highlight: ("layer": rgb("875a91"), "neuron/0/0": rgb("34785c")))
#network((1, 1), highlight-color: rgb("875a91"),
  highlight: ("layer/0": auto, "layer/1": rgb("34785c")))
