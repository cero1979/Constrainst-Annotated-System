# SRA Mozart/Oz Prototype

This directory contains the executable Mozart/Oz prototype for the finite
annotated Horn core, plus an experimental lifted rational-tree layer.

The current code implements the part used by the main correspondence theorem:

- finite knowledge lattices and finite bilattices;
- annotated Horn facts and rules;
- guarded `star`-hyperresolution;
- store normalization by headwise `join_k`;
- iterative saturation until a least fixpoint is reached;
- incremental body obligations computed with knowledge residual subtraction;
- explicit inconsistency through integrity rules deriving `false`.

## Files

- `oz/SRA.oz`: reusable Oz functor implementing the SRA ground solver.
- `oz/SRALifted.oz`: experimental lifted solver with explicit variables and rational-tree unification.
- `tests/TestSRA.oz`: regression tests for the article example, `ominus_k`, and Belnap FOUR.
- `tests/TestSRALifted.oz`: lifted tests for non-ground rules, repeated variables, contradictions, and cyclic terms.
- `benchmarks/residual_guard_benchmark.oz`: partial source obligations and residual-agenda equivalence.
- `examples/article_example.oz`: small runnable version of the running example.
- `examples/rational_tree_example.oz`: smoke test using cyclic Oz terms as fact heads.
- `examples/lifted_ancestor_example.oz`: non-ground recursive ancestor example.
- `Makefile`: compile and run targets.
- `docs/EXPERIMENTS.md`: interpretation of the contradiction-control benchmarks.

## Run

```sh
make -C sra-mozart test
make -C sra-mozart examples
make -C sra-mozart benchmarks
```

Direct compilation also works:

```sh
ozc -c sra-mozart/oz/SRA.oz -o sra-mozart/oz/SRA.ozf
ozc -c sra-mozart/tests/TestSRA.oz -o sra-mozart/tests/TestSRA.ozf
ozengine sra-mozart/tests/TestSRA.ozf
```

## API Sketch

```oz
B = {SRA.makeChain [bot l m h top] bot top}

Program =
   [{SRA.rule p h nil}
    {SRA.rule q m nil}
    {SRA.rule r m [{SRA.body p l} {SRA.body q l}]}]

Result = {SRA.saturate B Program}
Store = Result.store

ResidualResult = {SRA.saturateResidual B Program}
ResidualStore = ResidualResult.store
```

Facts are represented as `fact(atom:A ann:L)`.
Rules are represented as `rule(head:H ann:A body:BodyLits)`.
Negative atoms are represented as `neg(A)`.

`saturate` is the round-based semantic reference. `saturateResidual` keeps one
residual obligation per body literal and updates only rules affected by a
support event. The test suite and residual benchmark compare their saturated
stores.

## Lifted Experimental Layer

`oz/SRALifted.oz` adds explicit variables:

```oz
X = {RT.var x}
Y = {RT.var y}

{RT.rule ancestor(X Y) m [{RT.body parent(X Y) l}]}
```

The lifted solver performs body matching by rational-tree unification without an
occurs-check, carries substitutions across body literals, applies substitutions
to the head, and normalizes generated facts by headwise `join_k`.

It currently assumes range-restricted rules: every variable in the head should
be bound by the body, except for ground facts with empty bodies. Unsafe derived
heads with residual explicit variables are skipped.

The lifted module exposes both naive and indexed saturation:

```oz
Naive = {RT.saturate B Program}
Indexed = {RT.saturateIndexed B Program}
```

`saturateIndexed` filters candidate facts by predicate label and arity before
calling the rational-tree unifier. This preserves the result and reduces
irrelevant unification attempts.

## Benchmark Smoke Test

`benchmarks/residual_guard_benchmark.oz` validates the operational use of
`ominus_k`. On the source bilattice, the guard demand
`{s1,s2,s3}` evolves through the exact obligations
`{s1,s2,s3}`, `{s2,s3}`, `{s3}`, and `{}`. The benchmark also compares the
residual agenda with full round scans on four deterministic rule families; all
four stores agree.

The reported `fullRuleEvaluations` and `residualRuleActivations` fields count
logical work under the two schedulers. They do not constitute a wall-clock
performance comparison.

`benchmarks/lifted_noise_benchmark.oz` compares the naive and indexed candidate
loads on a recursive ancestor workload with unrelated noise facts.

Current sample output:

```text
benchmark(chainSize:10 facts:254 indexedCandidateLoad:63 indexedRounds:10 naiveCandidateLoad:762 naiveRounds:10 name:lifted_noise noiseFacts:200 sameStore:true)
```

`benchmarks/contradiction_benchmark.oz` validates the main semantic motivation:
controlling contradictions instead of collapsing them to a Boolean failure.

The matrix experiment creates every pair of positive/negative supports over
`[l m h top]`. A Boolean baseline can only report that 16 conflicts exist.
The SRA store additionally reports their grades:

```text
contradictionMatrix(
  pairs:16
  falseAnn:top
  gradeCounts:[count(ann:l n:7) count(ann:m n:5) count(ann:h n:3) count(ann:top n:1)]
  booleanCollapse:conflict)
```

The scale experiment mixes positive-only, negative-only, weak, medium, high,
and critical conflicts:

```text
contradictionScale(
  booleanConflicts:110
  falseAnn:top
  gradeCounts:[count(ann:l n:40) count(ann:m n:30) count(ann:h n:30) count(ann:top n:10)]
  booleanCollapse:conflict)
```

This is the empirical shape of the contribution: the unannotated view detects
conflict, while SRA preserves the informational strength of each conflict.

The current rational-tree example already uses native Oz cyclic terms:

```oz
X = f(X)
Y = g(X Y)
```

and propagates facts whose heads contain those regular trees. This verifies the
low-level representation path. The remaining research work is lifted
non-ground matching/unification across rule bodies and normalized fact heads.
