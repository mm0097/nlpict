#import "../../lib.typ": *
#let version = toml("../../typst.toml").package.version
#let t = sys.inputs.at("theme", default: "minimal")
#set document(title: "nlpict — a minimal visual language", author: "Jan Michel")
#set page(width: 297mm, height: 210mm, margin: 14mm, fill: white,
  footer: context text(size: 8pt, fill: rgb("333333"))[
    nlpict · v#version #h(1fr) #counter(page).display(n => if n < 10 { "0" + str(n) } else { str(n) })
  ])
#set text(font: "Helvetica", size: 10pt, fill: rgb("333333"))
#set par(leading: 0.6em)
#let title(number, body, note) = {
  text(size: 9pt, fill: rgb("333333"), weight: "bold")[nlpict / #number]
  v(4pt)
  text(size: 25pt, weight: "bold", body)
  v(5pt)
  note
  v(14pt)
}
#let fit(body, width: 126mm, height: 132mm) = context {
  let m = measure(body)
  let factor = calc.min(1, width / m.width, height / m.height)
  align(center, scale(x: factor * 100%, y: factor * 100%, reflow: true, body))
}
#let caption(body) = { v(7pt); text(size: 9pt, fill: rgb("333333"), body) }

#title("01", [A shared visual language for NLP.], [
  Pale gray neurons, quiet connections, outlined weights, and explicit mathematical operations.
])
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*From architecture to calculation* #v(8pt)
    #fit(network((3, 4, 2), theme: t, unit: 6mm, diameter: 1.15,
      layer-labels: ([Input], [Representation], [Output])), height: 65mm)
    #v(10pt)
    #fit(network((2, 2, 1), theme: t, unit: 7mm,
      weights: (((3, 1), (1, 2)), ((2, 1),)), biases: ((1, -2), (-0.5,))), height: 60mm)
    #caption[Labels and directions stay available when the calculation needs them.]],
  [*Inside an LSTM* #v(8pt)
    #fit(lstm-cell(theme: t, unit: 7mm, highlight: "forget"))
    #caption[Gates, products, junctions, and cell-state flow retain their distinct meanings.]],
)

#pagebreak()
#title("02", [Words stay separate. Representations stay aligned.], [
  Vocabulary headers contribute to matrix column width. Token boundaries and source offsets remain explicit.
])
#fit(skip-gram("cat", ("the", "sleeps"), theme: t, unit: 7mm, embedding: (1, 2),
  vocabulary: ("the", "cat", "sleeps"), output-weights: ((1, 0, -1), (0, 1, 1))),
  width: 260mm, height: 83mm)
#v(14pt)
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*Source characters and offsets* #v(8pt)
    #fit(tokenization("We can't wait.", ("We", "ca", "n't", "wait", "."), theme: t, unit: 6mm,
      highlight: "token/2"), height: 55mm)],
  [*Spans and BIO annotations* #v(8pt)
    #fit(span-annotations(("Ada", "Lovelace", "visited", "London"),
      (span(0, 2, "PER"), span(3, 4, "LOC")), theme: t, unit: 7mm), height: 55mm)],
)

#pagebreak()
#title("03", [Transformer computation.], [
  Attention, normalization, residual addition, and projection use consistent but distinct roles.
])
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*Residuals and normalization order* #v(8pt)
    #fit(transformer-block(kind: "decoder-only", norm: "pre", normalization: "rms",
      activation: "swiglu", theme: t, unit: 7mm))],
  [*Parallel heads and shared key/value projections* #v(8pt)
    #fit(multi-head-attention(heads: 4, kv-heads: 2, model-size: 8,
      theme: t, unit: 6mm, highlight: "kv-group/0"))],
)

#pagebreak()
#title("04", [Quantitative attention.], [
  A consistent numerical scale, visible values, and dashed mask borders preserve the meaning of attention patterns.
])
#let q = ((1, 0), (0, 1), (1, 1))
#let a = attention-matrix-data(q, q, q, causal: true)
#fit(attention-matrix(q, q, q, theme: t, unit: 7mm, causal: true,
  query-tokens: ("the", "cat", "sleeps"), key-tokens: ("the", "cat", "sleeps")),
  width: 260mm, height: 80mm)
#v(12pt)
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*Attention weights* #v(8pt)
    #fit(attention-map(a.weights, mask: a.mask, theme: t, unit: 7mm,
      query-tokens: ("the", "cat", "sleeps"), key-tokens: ("the", "cat", "sleeps")), height: 60mm)],
  [*Mask before softmax* #v(8pt)
    #fit(attention-mask(3, tokens: ("the", "cat", "sleeps"), theme: t, unit: 7mm), height: 60mm)],
)

#pagebreak()
#title("05", [Teach a path. Reveal a state. Leave an answer.], [
  Highlighting changes paint; blanking and staged visibility preserve occupied space.
])
#fit(gru-cell(theme: t, unit: 7mm, highlight: "reset-path", dim: true), width: 260mm, height: 73mm)
#v(10pt)
#let norm = normalization-scene(((1, 3), (2, 2)))
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*Exercise* #v(7pt) #fit(render(norm, theme: t, blank: "answers", unit: 6mm), height: 32mm)],
  [*Solution* #v(7pt) #fit(render(norm, theme: t, unit: 6mm), height: 32mm)],
)

#pagebreak()
#title("06", [Generation, caching, and automata.], [
  Token generation, reusable caches, and automata share typography and strokes while retaining their conventions.
])
#fit(kv-cache(("the", "cat"), theme: t, unit: 7mm, highlight: "cached"), width: 260mm, height: 65mm)
#v(12pt)
#grid(columns: (1fr, 1fr), gutter: 15mm,
  [*Generate and feed back* #v(8pt)
    #fit(autoregressive(("the",), ("cat", "sat"), theme: t, unit: 6mm,
      highlight: "feedback"), height: 50mm)],
  [*Initial states, accepting states, and self-loops* #v(8pt)
    #fit(diagram((state("q0", body: $q_0$, initial: true),
      state("q1", body: $q_1$, at: (3.6, 0), accepting: true)), theme: t,
      edges: (transition("q0", "q1", body: $a$), transition("q1", "q1", body: $b$))), height: 50mm)],
)
