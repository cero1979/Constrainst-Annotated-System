# Constrainst-Annotated-System

Reproducibility package for the SRA implementation and experiments.

The repository contains the Mozart/Oz implementation, the external iris slice,
the auxiliary Python baseline, the scripts used to regenerate the experimental
outputs, and the materialized tables and figures produced by the artifact.

## What is in the repository

- [sra-mozart/](sra-mozart): executable SRA prototype in Mozart/Oz.
- [scripts/reproduce.sh](scripts/reproduce.sh): one-command reproduction entrypoint.
- [scripts/materialize_results.py](scripts/materialize_results.py): parses benchmark exports and generates CSV/SVG artifacts.
- [results/](results): raw stdout, parsed JSON, CSV tables, SVG figures, and a generated result summary.

## Requirements

Core artifact:

- Mozart/Oz (`ozc`, `ozengine`)
- `make`
- Python 3

The result-generation script uses only the Python standard library. No extra
Python packages are required.

## Quick start

Run the complete artifact:

```sh
make reproduce
```

This command does five things:

1. cleans compiled `.ozf` files,
2. runs the Oz regression tests,
3. runs the runnable examples,
4. runs the benchmark suite and the external Python baseline,
5. materializes raw outputs, parsed JSON, CSV tables, SVG figures, and a
   verification report under [results/](results).

Run only the code-level checks:

```sh
make test
make benchmarks
```

## Expected outputs

After `make reproduce`, inspect these files first:

- [results/raw/test_stdout.txt](results/raw/test_stdout.txt)
- [results/raw/benchmark_stdout.txt](results/raw/benchmark_stdout.txt)
- [results/json/verification.json](results/json/verification.json)
- [results/RESULTS.md](results/RESULTS.md)

The verification report checks the headline values used by the artifact, including:

- contradiction scale at `k=40`: `160` conflicts,
- source-bilattice partial residuals: `2702`,
- residual guard trace: `2` proper partial obligations before discharge,
- residual agenda: the same saturated store as round-based propagation in all
  four scheduler cases,
- portfolio case: `approve=2`, `review=3`, `deny=3`,
- shared iris slice:
  - crisp baseline: `approve=4`, `conflict=6`, `reject=7`,
  - SRA: `approve=4`, `approve+review=2`, `review=4`, `reject=7`,
- indexing benchmark at `noise=400`:
  - naive candidate load: `1362`,
  - indexed candidate load: `63`.

If any of these checks fails, `scripts/materialize_results.py` exits with a
non-zero status.

## Generated tables

The repository commits the generated CSV tables so an external reviewer can
inspect the numbers without re-running anything, then regenerate them locally
to confirm they match:

- [results/tables/contradiction_scale.csv](results/tables/contradiction_scale.csv)
- [results/tables/residual_chain.csv](results/tables/residual_chain.csv)
- [results/tables/residual_source.csv](results/tables/residual_source.csv)
- [results/tables/residual_obligation.csv](results/tables/residual_obligation.csv)
- [results/tables/residual_scheduler.csv](results/tables/residual_scheduler.csv)
- [results/tables/portfolio_summary.csv](results/tables/portfolio_summary.csv)
- [results/tables/portfolio_rows.csv](results/tables/portfolio_rows.csv)
- [results/tables/portfolio_scale.csv](results/tables/portfolio_scale.csv)
- [results/tables/iris_summary.csv](results/tables/iris_summary.csv)
- [results/tables/iris_species_comparison.csv](results/tables/iris_species_comparison.csv)
- [results/tables/iris_conflict_rows.csv](results/tables/iris_conflict_rows.csv)
- [results/tables/indexing.csv](results/tables/indexing.csv)
- [results/tables/adversarial_indexing.csv](results/tables/adversarial_indexing.csv)
- [results/tables/rational_stress.csv](results/tables/rational_stress.csv)

## Generated figures

The figures are produced directly from the benchmark exports and written as
plain SVG files:

- [results/figures/contradiction_scale.svg](results/figures/contradiction_scale.svg)
- [results/figures/residual_scheduler.svg](results/figures/residual_scheduler.svg)
- [results/figures/portfolio_scale.svg](results/figures/portfolio_scale.svg)
- [results/figures/iris_shared_comparison.svg](results/figures/iris_shared_comparison.svg)
- [results/figures/indexing_load.svg](results/figures/indexing_load.svg)
- [results/figures/adversarial_indexing_load.svg](results/figures/adversarial_indexing_load.svg)

## How the artifact is organized

### Ground and lifted Oz code

The main solver modules are:

- [sra-mozart/oz/SRA.oz](sra-mozart/oz/SRA.oz)
- [sra-mozart/oz/SRALifted.oz](sra-mozart/oz/SRALifted.oz)

Regression tests:

- [sra-mozart/tests/TestSRA.oz](sra-mozart/tests/TestSRA.oz)
- [sra-mozart/tests/TestSRALifted.oz](sra-mozart/tests/TestSRALifted.oz)

Benchmarks:

- [sra-mozart/benchmarks/contradiction_benchmark.oz](sra-mozart/benchmarks/contradiction_benchmark.oz)
- [sra-mozart/benchmarks/residual_guard_benchmark.oz](sra-mozart/benchmarks/residual_guard_benchmark.oz)
- [sra-mozart/benchmarks/lifted_noise_benchmark.oz](sra-mozart/benchmarks/lifted_noise_benchmark.oz)
- [sra-mozart/benchmarks/q2_benchmark_suite.oz](sra-mozart/benchmarks/q2_benchmark_suite.oz)

### External comparison

The modest external-data comparison uses Fisher's iris measurements:

- [sra-mozart/data/iris_virginica_slice.csv](sra-mozart/data/iris_virginica_slice.csv)
- [sra-mozart/python/iris_external_baseline.py](sra-mozart/python/iris_external_baseline.py)

The benchmark suite and the Python baseline operate on the same slice and the
same threshold family so that the generated comparison is shared-data and
directly auditable.

## Notes for reviewers

- The raw Oz benchmark output is intentionally preserved in
  [results/raw/benchmark_stdout.txt](results/raw/benchmark_stdout.txt).
- The Q2 benchmark suite now emits compact export lines in addition to the
  human-readable records so the CSV tables and SVG figures are regenerated from
  exact machine-readable benchmark output rather than copied by hand.
- The artifact is deterministic on the included data and benchmark instances.
- The residual scheduler chart counts logical full-scan rule evaluations and
  residual rule activations. It is a mechanism-level comparison, not a
  wall-clock performance claim.
- The external comparison is against a crisp executable baseline, not against a
  second annotated-logic engine. That limitation is explicit in the generated
  summary.

## Minimal audit workflow

For a fast external check:

```sh
make reproduce
cat results/json/verification.json
```

For a deeper audit:

```sh
make reproduce
open results/figures/iris_shared_comparison.svg
```
