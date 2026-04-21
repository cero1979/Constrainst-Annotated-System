PYTHON ?= python3

.PHONY: reproduce test examples benchmarks paper clean

reproduce:
	./scripts/reproduce.sh

test:
	$(MAKE) -C sra-mozart test

examples:
	$(MAKE) -C sra-mozart examples

benchmarks:
	$(MAKE) -C sra-mozart benchmarks

paper:
	cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error SRA2.tex

clean:
	$(MAKE) -C sra-mozart clean
	rm -f results/raw/*.txt results/json/*.json results/tables/*.csv results/figures/*.svg results/RESULTS.md
	-rm -f SRA2.aux SRA2.fdb_latexmk SRA2.fls SRA2.log SRA2.out SRA2.pdf
	cd paper && latexmk -C SRA2.tex
