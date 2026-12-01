#import "../lib.typ": *
#set page(width: auto, height: auto, fill: none)
#let custom = theme(base: minimal,
  global: (fill: rgb("abcdef"), stroke: 0.9pt + rgb("654321")),
  components: (neuron: (fill: rgb("123456"), stroke: none), state: (fill: auto, stroke: auto)),
)
#diagram((
  node("inherited", [], role: "neuron"),
  node("absent", [], role: "neuron", at: (2, 0), fill: none, stroke: none),
  node("explicit", [], role: "neuron", at: (4, 0), fill: rgb("fedcba"), stroke: 1pt + rgb("112233")),
  state("global", body: [], at: (6, 0)),
), theme: custom)
#diagram((
  node("renderer", [], role: "neuron"),
  node("record", [], role: "neuron", at: (2, 0), fill: rgb("fedcba"), stroke: 1pt + rgb("112233")),
), theme: custom, fill: rgb("aa7711"), stroke: none)
