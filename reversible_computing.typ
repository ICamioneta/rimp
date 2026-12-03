#import "@preview/curryst:0.6.0": rule, prooftree

#set page(margin: (x: 2cm, y: 1.8cm))
#set text(font: "New Computer Modern")
#set par(spacing: 0.9em)
#show heading: set block(above: 1em, below: 0.6em)

// helpers
#let kw(x) = text(font: "DejaVu Sans Mono", size: 0.9em, x)
#let sf(x) = text(font: "Libertinus Serif", x)

#let ass = $::=$
#let sep = $thick | thick$

#title("Reversible Imp with Stacks")

#text(font: "Libertinus Serif", size: 1em, style: "italic")[RIMP, by Efa Rhys - 2466336]

Main reference: T. Yokoyama and R. Glück, A reversible programming language and its invertible self-interpreter. 2007, pp. 144–153. doi: 10.1145/1244381.1244404.

= Reversible Programming

RIMP extends IMP with reversible semantics and a reversible stack. Every command has a mechanical inverse, so any program can be run backwards to recover its inputs from its outputs, and earlier states are reached by executing backwards rather than by storing snapshots. The reversible control flow follows Yokoyama and Glück; the stacks and the adaptation of assignment and program state are my own additions.

Assignment is replaced by += and ^=, whose right-hand side may be a number, a location or a boolean (1 for true, 0 for false) that must not mention the target location. A conditional "if b then c else c fi b" makes an assert after the branch that matches the truth of the test. A loop "from b do c0 loop c1 until b" asserts its first condition on entry and its negation on every loop. Stacks preserve information by moving values: `push` zeroes its source, and `pop` requires a zero destination. Programs start with all locations at 0 and all stacks empty, with command-line arguments loaded into L0, L1, … The result is the final contents of the Out stack. A violated assertion, a pop from an empty stack, or a pop into a nonzero location is a stuck configuration.

== Reference paper

My inspiration for this extension of IMP is the concept of reversible programming, with the paper as an exemplary work on the flagship reversible language: Janus. The most interesting idea is that every statement is forward and backwards deterministic, so each line of code is locally invertible. The two design choices that make this work are bijective updates and assertions on conditionals and loops. Bijective updates requires the assigned variable not appear in the right-hand side of assignment, which means expressions can remain lossy and non-injective. Assertions on conditions record what branch was taken. The assertion of a loop record when it starts and stops iterating. These are thrown away by conventional languages.

RIMP adopts both of these choices directly. With `+=` and `^=` and no self-refferential assignment and Janus-style `fi` and `from` assertions. My departure from Janus is data structures. Janus has integers and arrays, so the authors build stacks using an array, pointer, and a swap. In RIMP, stacks are native. `push` and `pop` are inverses.

= Formal Grammar

RIMP inherits IMP as defined on the slides. The syntax is stated in full, and unfamiliar constructs have their semantics defined below. Familiar constructs have semantics defined on the slides.

Most IMP semantics and syntax remains intact. Assignment is gone and replaced with $+=$ and $"^="$ with #sf[RVal] to restrict the assignment to other variables and booleans. Xor "^" is also added to AExp. True and false can evaluate to 1 and 0 respectively. Also, RIMP has stacks. Reversible stacks.

#grid(
  columns: (auto, auto, auto, 1fr),
  column-gutter: 0.5em,
  row-gutter: 1em,
  align: (right, left, left, left),

  sf[AExp:], $a$, ass,
  [$n sep X sep a + a sep a - a sep a * a sep a "^" a$],

  sf[BExp:], $b$, ass,
  [#kw[true] $sep$ #kw[false] $sep a = a sep a lt.eq a sep not b sep b and b sep b or b$],

  sf[RVal:], $r$, ass,
  [$a sep b$],

  sf[Com:], $c$, ass,
  [#kw[skip] $sep Y += r sep Y "^=" r sep c;c sep$
    #kw[if] $b$ #kw[then] $c$ #kw[else] $c$ #kw[fi] $b$],
    [],[],[],[$sep$ #kw[from] $b$ #kw[do] $c$ #kw[loop] $c$ #kw[until] $b sep X$ #kw[push] $bb(X) sep X$ #kw[pop] $bb(X)$],
)

#v(0.3em)

where

#pad(left: 2em)[
  $n in sans("Num") quad "Bool" = {kw("true"), kw("false")} quad X, Y in sans("Loc") quad bb(X) in sans("StackLoc") quad X eq.not Y$
]

= Formal Semantics

For semantics, I sometimes put $sigma, lambda$ in brackets to denote their changed state.

== Program State

All locations are initially 0

We add two new given sets: #kw[List] and #kw[StackLoc].

#kw[List] is recursively defined by constructing integers:

$
bb(Z)"*" ::= \[] quad sep quad n :: x s quad quad
(n in bb(Z), x s in bb(Z)"*")
$

#kw[StackLoc] are stack locations, just like #kw[Loc].

The typical metavariables are:

#list(
  [$"xs", "vs" in sans("List")$],
  [$bb(X), bb(Y) in sans("StackLoc")$]
)

If $Sigma$ is the set of functions $sans("Loc") -> sans("Num")$, then we can also define:

Let $Lambda$ be the set of functions $sans("StackLoc") -> sans("List")$

The program state can be expressed as $(sigma, lambda)$ where $sigma$ is the location store and $lambda$ is the stack store.

The operational semantics of RIMP is defined by the relations:

#grid(
  columns: (auto, auto, auto, auto),
  column-gutter: 4em,

  [$lr(chevron.l sigma, lambda, a chevron.r) arrow.b.double n$],
  [$lr(chevron.l sigma, lambda, b chevron.r) arrow.b.double t$],
  [$lr(chevron.l sigma, lambda, c chevron.r) arrow.b.double (sigma, lambda)'$],
  [$lr(chevron.l sigma, lambda, bb(X) chevron.r) arrow.b.double "xs"$],
)

Note that the fourth relation is only required by the assertion involved in the #kw[pop] operational semantics.

For updating stack locations:

$
lambda[bb(X) arrow.r.bar "xs"](bb(Y)) = cases(
  "xs" & "if" bb(X) = bb(Y),
  lambda(bb(Y)) & "otherwise"
)
$

== Stack Operations

Stack operation semantics are:

#align(center)[
  #prooftree(
    rule(
      name: [Push],
      $lr(chevron.l sigma, lambda, X sans("push") bb(X) chevron.r) arrow.b.double
      sigma[X arrow.r.bar 0], (sigma, lambda[bb(X) arrow.r.bar sigma(X) :: lambda(bb(X))])$,
    )
  )

  #grid(
    columns: (1fr, 1fr),
    align: center,
    prooftree(
      rule(
        name: [Pop],
        $lr(chevron.l sigma, lambda, X chevron.r) arrow.b.double 0$,
        $lr(chevron.l sigma, lambda, bb(X) chevron.r) arrow.b.double n :: "xs"$,
        $lr(chevron.l sigma, lambda, X sans("pop") bb(X) chevron.r) arrow.b.double
        (sigma[X arrow.r.bar n], lambda[bb(X) arrow.r.bar "xs"])$,
      )
    ),
    prooftree(
      rule(
        name: [List],
            $lr(chevron.l sigma, lambda, bb(X) chevron.r) arrow.b.double lambda(bb(X))$,
      )
    )
  )
]

In text, the push operation updates $X$ to $0$, and $bb(X)$ to a new list defined as the element $sigma(X)$ prepended to the list $lambda(bb(X))$.

The pop operation requires $X$ to evaluate as $0$, or the semantics gets stuck. It also requires $bb(X)$ to evaluate to a list that can be expressed as $x::"xs"$. Note here that in the relation reserved specifically for pop, $"xs"$ is used as a metavariable for a list. In this case, $"xs"$ becomes $x::"xs"$.

The state change in the pop operation is that $X$ becomes the head of $bb(X)$ and $bb(X)$ becomes the tail of itself.

I am not required to show these are reversible, but the assertions on the pop mean a push must have happened before.

== Reversible Updates

The new $"^="$ and $+=$ as a replacement for $:=$ (assignment) need definition.

#grid(
  columns: (1fr, 1fr),
  align: center,
  row-gutter: 1em,
  prooftree(
    rule(
      name: [PlusAss],
      $lr(chevron.l sigma, lambda, r chevron.r) arrow.b.double m$,
      $lr(chevron.l sigma, lambda, X + m chevron.r) arrow.b.double n$,
      $lr(chevron.l sigma, lambda, X += r chevron.r) arrow.b.double (sigma[X arrow.r.bar n], lambda)$,
    )
  ),

  prooftree(
    rule(
      name: [XorAss],
      $lr(chevron.l sigma, lambda, r chevron.r) arrow.b.double m$,
      $lr(chevron.l sigma, lambda, X "^" m chevron.r) arrow.b.double n$,
      $lr(chevron.l sigma, lambda, X "^=" r chevron.r) arrow.b.double (sigma[X arrow.r.bar n], lambda)$,
    )
  ),

  prooftree(
    rule(
      name: [Xor],
      $lr(chevron.l sigma, lambda, a_0 chevron.r) arrow.b.double m$,
      $lr(chevron.l sigma, lambda, a_1 chevron.r) arrow.b.double n$,
      $lr(chevron.l sigma, lambda, a_0 "^" a_1 chevron.r) arrow.b.double m "^" n$,
    )
  ), [],

  prooftree(
    rule(
      name: [EvalTrue],
      $lr(chevron.l sigma, lambda, b chevron.r) arrow.b.double "true"$,
      $lr(chevron.l sigma, lambda, r chevron.r) arrow.b.double 1$,
    )
  ),

  prooftree(
    rule(
      name: [EvalFalse],
      $lr(chevron.l sigma, lambda, b chevron.r) arrow.b.double "false"$,
      $lr(chevron.l sigma, lambda, r chevron.r) arrow.b.double 0$,
    )
  ),
)

Here, $r$ is evaluated with the normal $n$ or $X$ derivation rule, while the potential incoming boolean gets a simple conversion rule.

== Reversible Control Flow

Assertions and reversible semantics for #kw[if] and #kw[while] (now #kw[loop]). These were made with heavy reference to the source, which is why I felt they alone were not enough of an extension. I will also not be explaining them in text, their understanding is best achieved by looking at how control flow works in syntax. They are also quite verbose, so they might be a bit smaller to fit.

#align(center)[

  #prooftree(
    rule(
      name: [IfTrue],
      $lr(chevron.l sigma, lambda, b_0 chevron.r) arrow.b.double "true"$,
      $lr(chevron.l sigma, lambda, c_0 chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l (sigma, lambda)', b_1 chevron.r) arrow.b.double "true"$,
      $lr(chevron.l sigma, lambda, "if" b_0 "then" c_0 "else" c_1 "fi" b_1 chevron.r) arrow.b.double (sigma, lambda)'$,
    )
  )
  #prooftree(
    rule(
      name: [IfFalse],
      $lr(chevron.l sigma, lambda, b_0 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l sigma, lambda, c_1 chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l (sigma, lambda)', b_1 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l sigma, lambda, "if" b_0 "then" c_0 "else" c_1 "fi" b_1 chevron.r) arrow.b.double (sigma, lambda)'$,
    )
  )


  #prooftree(
    rule(
      name: [LoopMain],
      $lr(chevron.l sigma, lambda, b_0 chevron.r) arrow.b.double "true"$,
      $lr(chevron.l sigma, lambda,\ _"loop1" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l sigma, lambda, b_1 chevron.r) arrow.b.double "true"$,
      $lr(chevron.l sigma, lambda, "from" b_0 "do" c_0 "loop" c_1 "until" b_1 chevron.r) arrow.b.double (sigma, lambda)'$,
    )
  )

  #grid(
    columns: (1fr, 1fr),
    align: center,
    prooftree(
      rule(
        name: [Loop1Base],
        $lr(chevron.l sigma, lambda, c_0 chevron.r) arrow.b.double (sigma, lambda)'$,
        $lr(chevron.l sigma, lambda, \ _"loop1" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)'$,
      )
    ),
    prooftree(
      rule(
        name: [Loop2Base],
        $lr(chevron.l sigma, lambda, c_1 chevron.r) arrow.b.double (sigma, lambda)'$,
        $lr(chevron.l sigma, lambda, \ _"loop2" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)'$,
      )
    ),
  )

  #align(left)[In the following rules, there isn't enough space on the page for all 5 clauses to fit side-by-side, so they wrap around.]

  #prooftree(
    rule(
      name: [Loop1Rec],
      $lr(chevron.l sigma, lambda, c_0 chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l (sigma, lambda)', b_1 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l (sigma, lambda)',\ _"loop2" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)''$,
      $lr(chevron.l (sigma, lambda)'', b_0 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l (sigma, lambda)'', c_0 chevron.r) arrow.b.double (sigma, lambda)'''$,
      $lr(chevron.l sigma, lambda, \ _"loop1" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)'''$,
    )
  )

  #prooftree(
    rule(
      name: [Loop2Rec],
      $lr(chevron.l sigma, lambda, c_1 chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l (sigma, lambda)', b_0 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l (sigma, lambda)',\ _"loop1" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)''$,
      $lr(chevron.l (sigma, lambda)'', b_1 chevron.r) arrow.b.double "false"$,
      $lr(chevron.l (sigma, lambda)'', c_1 chevron.r) arrow.b.double (sigma, lambda)'''$,
      $lr(chevron.l sigma, lambda, \ _"loop2" (b_0, c_0, c_1, b_1) chevron.r) arrow.b.double (sigma, lambda)'''$,
    )
  )
]

== Other Commands

Due to the new state, all old commands are subtly changed.

#grid(
  columns: (1fr, 1fr),
  align: center,
  prooftree(
    rule(
      name: [Skip],
      $lr(chevron.l sigma, lambda, "skip" chevron.r) arrow.b.double (sigma, lambda)$,
    )
  ),

  prooftree(
    rule(
      name: [Seq],
      $lr(chevron.l sigma, lambda, c_0 chevron.r) arrow.b.double (sigma, lambda)'$,
      $lr(chevron.l (sigma, lambda)', c_1 chevron.r) arrow.b.double (sigma, lambda)''$,
      $lr(chevron.l sigma, lambda, c_0 ";" c_1 chevron.r) arrow.b.double (sigma, lambda)''$,
    )
  )
)

= Implementation

The interpreter is implemented in Rust, with the following pipeline:

+ Tokenise with #link("https://docs.rs/logos/latest/logos/")[Logos]
+ Parse with LR(1) to AST with #link("https://lalrpop.github.io/lalrpop/")[LALRPOP], using an unambiguous version of the grammar in a `.lalrpop` file
+ Evaluate AST

In addition to the standard parsing of the language, the interpreter also provides I/O features to the language, which it is conventionally missing:

- Before evaluation, program arguments are pushed to the `in` stack in reverse order
- After evaluation. the contents of the `out` stack are read and displayed head-last.

Theoretically, if the contents of the `out` stack were statically read, the program could be fully reversed. My interpreter does not implement reversing a program, but command inversions are listed in the program description.

A crucial note about example programs is that they ask for non-injective functions. For that reason, their outputs necessarily include leftover values. The first number in the output is the result, and other numbers are necessary for reversibility. `readme.md` provides comprehensive explanations.

= Example program

`rimp
n pop in;

if n < 256 then
    p += 1;
    from i = 0 loop t += 2*p; p push pw; p <=> t; i += 1 until i = 8;
    from i = 8 do
        t pop pw;
        p -= 2*t;
        p <=> t;
        if n >= p then n -= p; bit += 1 fi bit = 1;
        bit push out;
        i -= 1
    until i = 0;
    p -= 1
fi n < 256;

if n != 0 then n push out; m pop out else m pop out
fi m >= 256;
m push out
`

This program calculates the binary representation of a decimal number in 8 bits. If it's not representable in 8 bits, it just outputs the number. It uses stacks, its input is consumed within the program, and it's reversible without reversing itself. The first loop calculates powers of 2 and pushes them to a stack to be used later. The second loop takes the power value from the stack and greedily decomposes n to its binary counterpart. The final conditional performs some shuffling to ensure the output is reversible. In the examples, it's `binary8.rimp` and it can be un-called with `unbinary8.rimp`.

= AI Usage

AI was used in this project to aid in the Rust implementation. Generated output demonstrated rust features, which I then understood and applied to my project. For example, the model would produce an example of how to use enum for ASTs, and I will use that example to build my own AST. AI was used to implement the parser and the unambiguous LALRPOP grammar. AI was also used in this document to catch typos and minorr errors (e.g. mixing "false"/"true" in loop semantics.)
