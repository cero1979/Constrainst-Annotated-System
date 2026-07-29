OZC ?= ozc
OZENGINE ?= ozengine
PYTHON ?= python3

.PHONY: all test examples benchmarks clean

all: oz/SRA.ozf oz/SRALifted.ozf tests/TestSRA.ozf tests/TestSRALifted.ozf examples/article_example.ozf examples/rational_tree_example.ozf examples/lifted_ancestor_example.ozf

oz/SRA.ozf: oz/SRA.oz
	$(OZC) -c $< -o $@

oz/SRALifted.ozf: oz/SRALifted.oz
	$(OZC) -c $< -o $@

tests/TestSRA.ozf: tests/TestSRA.oz oz/SRA.ozf
	$(OZC) -c $< -o $@

tests/TestSRALifted.ozf: tests/TestSRALifted.oz oz/SRA.ozf oz/SRALifted.ozf
	$(OZC) -c $< -o $@

examples/article_example.ozf: examples/article_example.oz oz/SRA.ozf
	$(OZC) -c $< -o $@

examples/rational_tree_example.ozf: examples/rational_tree_example.oz oz/SRA.ozf
	$(OZC) -c $< -o $@

examples/lifted_ancestor_example.ozf: examples/lifted_ancestor_example.oz oz/SRA.ozf oz/SRALifted.ozf
	$(OZC) -c $< -o $@

benchmarks/lifted_noise_benchmark.ozf: benchmarks/lifted_noise_benchmark.oz oz/SRA.ozf oz/SRALifted.ozf
	$(OZC) -c $< -o $@

benchmarks/contradiction_benchmark.ozf: benchmarks/contradiction_benchmark.oz oz/SRA.ozf
	$(OZC) -c $< -o $@

benchmarks/residual_guard_benchmark.ozf: benchmarks/residual_guard_benchmark.oz oz/SRA.ozf
	$(OZC) -c $< -o $@

benchmarks/q2_benchmark_suite.ozf: benchmarks/q2_benchmark_suite.oz oz/SRA.ozf oz/SRALifted.ozf
	$(OZC) -c $< -o $@

test: all
	$(OZENGINE) tests/TestSRA.ozf
	$(OZENGINE) tests/TestSRALifted.ozf

examples: all
	$(OZENGINE) examples/article_example.ozf
	$(OZENGINE) examples/rational_tree_example.ozf
	$(OZENGINE) examples/lifted_ancestor_example.ozf

benchmarks: benchmarks/lifted_noise_benchmark.ozf benchmarks/contradiction_benchmark.ozf benchmarks/residual_guard_benchmark.ozf benchmarks/q2_benchmark_suite.ozf
	$(OZENGINE) benchmarks/lifted_noise_benchmark.ozf
	$(OZENGINE) benchmarks/contradiction_benchmark.ozf
	$(OZENGINE) benchmarks/residual_guard_benchmark.ozf
	$(OZENGINE) benchmarks/q2_benchmark_suite.ozf
	$(PYTHON) python/iris_external_baseline.py

clean:
	rm -f oz/*.ozf tests/*.ozf examples/*.ozf benchmarks/*.ozf
