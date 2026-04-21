# Implementation Plan for a Journal-Grade SRA Solver

## Implemented Now

The current prototype implements the executable ground core of the article:

- finite bilattice interface over the knowledge order;
- finite chain bilattices;
- Belnap FOUR under the knowledge order;
- `ominus_k`;
- annotated facts and Horn rules;
- `star`-hyperresolution;
- normalized stores using `join_k`;
- saturation to a least fixpoint;
- integrity rules deriving `false`;
- smoke support for native Oz rational trees as fact heads.
- an experimental lifted solver with explicit variables, rule-body unification,
  substitution propagation, dynamic contradiction detection, and native cyclic
  Oz terms in facts.
- predicate/arity filtering for lifted body matching through
  `saturateIndexed`;
- a first noise benchmark reporting naive vs indexed candidate load.

This layer is the semantic reference implementation.

## Next Engineering Phase

The next phase is the lifted rational-tree solver:

1. Add an agenda so only changed atoms reactivate dependent rules.
2. Add explicit rule-safety checks and diagnostics.
3. Add canonical regular-tree representatives for benchmark accounting.
4. Add benchmark generators and CSV output.
5. Compare against bounded grounding and CHR/SWI-Prolog baselines.

## Termination Discipline

Full rational-tree CLP can generate infinitely many regular terms. A publishable
implementation must make the finite fragment explicit. Candidate controls:

- bounded term depth before cycle abstraction;
- finite set of constructor symbols and rule variables;
- canonical regular-tree representatives;
- widening from growing terms to cyclic representatives;
- user-declared finite domains for selected variables.

## Benchmark Families

1. Ground article examples and randomized finite Horn programs.
2. Native rational-tree equality and cyclic-term propagation.
3. Lifted recursive programs over regular terms.
4. Inconsistency/refutation workloads deriving `false`.
5. Ablation studies:
   - naive rounds vs agenda;
   - no indexing vs predicate/arity indexing;
   - no normalization vs headwise `join_k`;
   - acyclic terms vs cyclic terms.

## Baselines

- bounded grounding plus the current ground engine;
- SWI-Prolog with rational trees;
- a CHR encoding of annotated propagation;
- optionally XSB/tabling for recursive fixed-point workloads.

## Minimal Paper Artifact

A Q2/Q1-quality artifact should include:

- the Oz implementation;
- the ground semantic reference;
- benchmark generators;
- raw data;
- scripts to reproduce all figures;
- a formal statement of the lifted fragment and its termination condition.
