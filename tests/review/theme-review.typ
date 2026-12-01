#import "../../lib.typ": *
#set page(width: 320mm, height: 228mm, margin: 14mm, fill: white)
#set text(font: "DejaVu Sans Mono", size: 10pt, fill: rgb("303438"))
#set par(leading: 0.6em)
#let fitted(body, width: 137mm, height: 152mm) = context {
  let size = measure(body)
  let factor = calc.min(1, width / size.width, height / size.height)
  align(center, scale(x: factor * 100%, y: factor * 100%, reflow: true, body))
}
#let compare(title, description, draw) = {
  text(size: 21pt, weight: "bold")[nlpict / #title]
  v(4pt)
  description
  v(14pt)
  grid(columns: (1fr, 1fr), gutter: 12mm,
    [*classic* #v(10pt) #fitted(draw(classic))],
    [*minimal* #v(10pt) #fitted(draw(minimal))],
  )
}

#compare("Architecture", [Neutral neurons, transparent canvas, quiet connections.
  Minimal omits automatic labels and arrowheads; both remain available.], t => network(
  (3, 5, 4, 2), theme: t, unit: 8mm, diameter: 1.15,
  gap: (3.3, 1.8), layer-labels: ([Input], [Hidden 1], [Hidden 2], [Output]),
))

#pagebreak()
#compare("Numerical detail", [Supplied weights, biases, and directions remain visible.
  Mathematical expressions retain mathematical typography.], t => network(
  (2, 2, 1), theme: t, unit: 9mm,
  weights: (((3, 1), (1, 2)), ((2, 1),)), biases: ((1, -2), (-0.5,)),
  layer-labels: ([Input], [Hidden], [Output]),
))

#pagebreak()
#compare("Teaching views", [Focus uses an outline as well as color. Painted neurons
  fade with their connections. Blanking answers preserves the solution layout.], t => {
  network((2, 2, 1), theme: t, unit: 7mm,
    weights: (((3, 1), (1, 2)), ((2, 1),)), biases: ((1, -2), (-0.5,)),
    highlight: ("neuron/1/0", "weights/0/0/1"), dim: true)
  v(8mm)
  network((2, 2, 1), theme: t, unit: 7mm,
    weights: (((3, 1), (1, 2)), ((2, 1),)), biases: ((1, -2), (-0.5,)),
    blank: ("weights", "layer/1", "layer/2"))
})

#let layers = (4, 5, 4, 2)
#let weights = range(layers.len() - 1).map(l => range(layers.at(l + 1)).map(i =>
  range(layers.at(l)).map(j => calc.pow(-1, i + j) * ((l + 1) * 100 + (i + 1) * 10 + j + 1) / 100)))
#pagebreak()
#compare("48 weighted connections", [Signed decimal weights, automatic spacing, and
  transparent labels. Dense graphs can still cross other edges' labels.], t => network(
  layers, weights: weights, theme: t,
  layer-labels: ([Input], [Hidden 1], [Hidden 2], [Output]),
))

#pagebreak()
#text(size: 21pt, weight: "bold")[nlpict / Typography and surfaces]
#v(4pt)
The portable preset uses bundled DejaVu Sans Mono. A document can supply its
own proportional sans-serif. Mathematics uses a separate font in either case.
#v(12pt)
#grid(columns: (1fr, 1fr), gutter: 12mm,
  [*Bundled sans-serif* #v(10pt)
    #fitted(network((2, 3, 1), theme: minimal, show-labels: true, arrows: true,
      layer-labels: ([Input features], [Hidden representation], [Prediction])))],
  [*Document sans-serif (Helvetica)* #v(10pt)
    #set text(font: "Helvetica")
    #fitted(network((2, 3, 1), theme: minimal, font: none, show-labels: true, arrows: true,
      layer-labels: ([Input features], [Hidden representation], [Prediction])))],
)
#v(12mm)
#let dark = theme(base: minimal, global: (text-fill: rgb("eef0f2"), stroke: 0.6pt + rgb("9ca4ab"),
  dim-fill: rgb("454b51"), dim-text: rgb("7d858d"), dim-stroke: 0.45pt + rgb("51585f"),
  highlight-color: rgb("9ccbd8")))
#block(width: 100%, fill: rgb("252a30"), inset: 12pt)[
  #text(fill: rgb("eef0f2"))[*Custom theme on a dark document surface*]
  #v(5pt)
  #fitted(network((2, 3, 1), theme: dark, unit: 6mm,
    highlight: "neuron/1/1", dim: true), width: 260mm, height: 48mm)
]

#pagebreak()
#compare("LSTM paths", [Gates, mathematical operators, junctions, and cell enclosures
  retain their semantic distinctions.], t => lstm-cell(theme: t, unit: 8mm, highlight: "forget"))

#pagebreak()
#compare("GRU paths", [Follow the reset contribution through the candidate state.
  Dimming now includes painted surfaces.], t => gru-cell(theme: t, unit: 7mm,
  highlight: "reset-path", dim: true))

#pagebreak()
#compare("Transformer block", [Pre-normalization, residual additions, and attention
  remain on their mathematical paths.], t => transformer-block(theme: t, unit: 8mm,
  kind: "decoder-only", norm: "pre", normalization: "rms", activation: "swiglu"))

#pagebreak()
#compare("Attention heads", [Projection, attention, and concatenation use semantic
  roles while query and KV sharing remain explicit.], t => multi-head-attention(theme: t,
  heads: 4, kv-heads: 2, model-size: 8, unit: 8mm, highlight: "kv-group/0"))

#pagebreak()
#compare("Vocabulary headers", [Header words contribute to matrix column width.
  The, cat, and sleeps remain separate above the output weights.], t => skip-gram(
  "cat", ("the", "sleeps"), theme: t, embedding: (1, 2),
  vocabulary: ("the", "cat", "sleeps"), output-weights: ((1, 0, -1), (0, 1, 1))))

#pagebreak()
#compare("Text representations", [Token boundaries, source offsets, span brackets,
  and BIO relationships keep their educational meaning.], t => {
  tokenization("We can't wait.", ("We", "ca", "n't", "wait", "."), theme: t,
    unit: 7mm, highlight: "token/2")
  v(12mm)
  span-annotations(("Ada", "Lovelace", "visited", "London"),
    (span(0, 2, "PER"), span(3, 4, "LOC")), theme: t, unit: 7mm)
})

#pagebreak()
#compare("Quantitative attention", [Color represents weight on a fixed zero-to-one
  scale. Minimal adds numeric swatches and dashed mask borders.], t => attention-map(
  ((0, 0.25, 0.75), (0.25, 0, 0.75), (0, 0, 1)),
  mask: ((true, false, false), (false, true, false), (true, true, false)),
  query-tokens: ("the", "cat", "sleeps"), key-tokens: ("the", "cat", "sleeps"),
  theme: t, highlight: "query/0", dim: true))

#pagebreak()
#compare("Dependency structure", [Arcs stay directed from head to dependent.
  Relation labels and token boundaries stay visible.], t => dependencies(
  ("She", "enjoys", "natural", "language", "processing", "."),
  (1, none, 3, 4, 1, 1), ("nsubj", "root", "amod", "compound", "obj", "punct"),
  theme: t, unit: 8mm, highlight: "arc/4"))

#pagebreak()
#compare("Generation and caches", [Project the new token and reuse previous keys
  and values. The cache dimensions remain unchanged.], t => kv-cache(("the", "cat"),
  theme: t, unit: 7mm, highlight: "cached"))

#pagebreak()
#compare("Automaton conventions", [Initial arrows, double accepting rings, and
  self-loops are preserved. State styling is distinct from neuron styling.], t => diagram((
  state("q0", body: $q_0$, initial: true), state("q1", body: $q_1$, at: (3.6, 0), accepting: true),
), edges: (transition("q0", "q1", body: $a$), transition("q1", "q1", body: $b$)), theme: t))
