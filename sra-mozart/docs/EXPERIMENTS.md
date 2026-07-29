# Experiments for Residual Propagation and Contradiction Control

The main empirical motivation of the SRA prototype is not raw speed over
Boolean Horn reasoning. The key claim is semantic: an annotated system can
detect contradictions while preserving their informational strength.

The benchmark in `benchmarks/contradiction_benchmark.oz` is designed to make
that claim visible.

## Experiment 1: Incremental Residual Guards

`benchmarks/residual_guard_benchmark.oz` connects residual subtraction to rule
execution. For a source demand `{s1,s2,s3}`, independent support events produce:

```text
initial  = {s1,s2,s3}
after s1 = {s2,s3}
after s2 = {s3}
after s3 = {}
```

The last residual is bottom, so the guarded rule becomes enabled. The benchmark
checks that residual-agenda saturation and the round-based reference semantics
produce the same store.

Four synthetic cases compare logical scheduler work. With `160` active rules
and `640` dormant rules, full round scans account for `129762` rule
evaluations, while the residual agenda records `160` rule activations and `160`
residual updates. These are deterministic operation counts, not wall-clock
measurements: the current prototype still uses simple lists internally.

## Experiment 2: Contradiction Matrix

The knowledge chain is:

```text
bot < l < m < h < top
```

The benchmark creates all positive/negative support pairs over:

```text
[l, m, h, top] x [l, m, h, top]
```

For each atom `A`, the program contains:

```text
A : pos
neg(A) : neg
```

The SRA integrity rule derives:

```text
false : top meet_k pos meet_k neg
```

In a chain, this is the minimum of the two supports. Therefore the expected
distribution over 16 contradictions is:

```text
l   -> 7
m   -> 5
h   -> 3
top -> 1
```

Current output:

```text
contradictionMatrix(
  booleanCollapse:conflict
  falseAnn:top
  gradeCounts:[count(ann:l n:7) count(ann:m n:5) count(ann:h n:3) count(ann:top n:1)]
  pairs:16)
```

A Boolean baseline can report only:

```text
conflict
```

SRA reports both global inconsistency (`falseAnn:top`) and the distribution of
contradiction strengths.

## Experiment 3: Scaled Mixed Contradictions

The second experiment mixes:

- positive-only facts;
- negative-only facts;
- weak conflicts;
- low conflicts;
- medium conflicts;
- high conflicts;
- critical conflicts.

Current output:

```text
contradictionScale(
  booleanCollapse:conflict
  booleanConflicts:110
  falseAnn:top
  gradeCounts:[count(ann:l n:40) count(ann:m n:30) count(ann:h n:30) count(ann:top n:10)]
  storeFacts:301
  totalRules:300)
```

The Boolean view preserves the number of conflicting atoms (`110`) but loses
the distribution. The annotated view distinguishes:

```text
40 weak/low contradictions
30 medium contradictions
30 high contradictions
10 critical contradictions
```

This is the practical contribution: contradiction is not just a terminal error.
It becomes a first-class derived fact whose annotation can be used for ranking,
filtering, alerting, provenance analysis, or inconsistency-tolerant reasoning.

## How to Run

```sh
make -C sra-mozart benchmarks
```

The benchmarks are deterministic and have no external dependencies beyond
Mozart/Oz.
