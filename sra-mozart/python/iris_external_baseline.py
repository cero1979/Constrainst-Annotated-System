#!/usr/bin/env python3
from __future__ import annotations

import csv
from collections import Counter
from pathlib import Path


DATA = Path(__file__).resolve().parents[1] / "data" / "iris_virginica_slice.csv"


def non_sra_outcome(row: dict[str, str]) -> tuple[str, str]:
    sl = float(row["sepal_length_cm"])
    pl = float(row["petal_length_cm"])
    pw = float(row["petal_width_cm"])

    positives = [
        pw >= 1.8,
        pl >= 5.1,
        sl >= 6.5,
    ]
    negatives = [
        pw < 1.7,
        pl < 5.1,
        sl < 6.0,
    ]

    has_pos = any(positives)
    has_neg = any(negatives)

    if has_pos and has_neg:
        return "conflict", "conflict"
    if has_pos:
        return "approve", "clear"
    if has_neg:
        return "reject", "clear"
    return "undecided", "none"


def main() -> None:
    counts = Counter()
    by_species = Counter()
    rows = []
    export_rows = []

    with DATA.open(newline="") as fh:
        reader = csv.DictReader(fh)
        for row in reader:
            outcome, conflict = non_sra_outcome(row)
            rows.append(
                "row(id:{id} species:{species} outcome:{outcome} conflict:{conflict})".format(
                    id=row["row_id"],
                    species=row["species"],
                    outcome=outcome,
                    conflict=conflict,
                )
            )
            export_rows.append(
                "EXPORT_IRIS_BASELINE_ROW,id={id},species={species},outcome={outcome},conflict={conflict}".format(
                    id=row["row_id"],
                    species=row["species"],
                    outcome=outcome,
                    conflict=conflict,
                )
            )
            counts[outcome] += 1
            by_species[(row["species"], outcome)] += 1

    species_parts = []
    for species, outcome in sorted(by_species):
        species_parts.append(
            "count(species:{species} outcome:{outcome} n:{n})".format(
                species=species,
                outcome=outcome,
                n=by_species[(species, outcome)],
            )
        )

    print(
        "irisExternalBaseline(summary(total:{total} approve:{approve} conflict:{conflict} reject:{reject} undecided:{undecided} bySpecies:[{species}] rows:[{rows}]))".format(
            total=sum(counts.values()),
            approve=counts["approve"],
            conflict=counts["conflict"],
            reject=counts["reject"],
            undecided=counts["undecided"],
            species=" ".join(species_parts),
            rows=" ".join(rows),
        )
    )

    print(
        "EXPORT_IRIS_BASELINE_SUMMARY,total={total},approve={approve},conflict={conflict},reject={reject},undecided={undecided}".format(
            total=sum(counts.values()),
            approve=counts["approve"],
            conflict=counts["conflict"],
            reject=counts["reject"],
            undecided=counts["undecided"],
        )
    )

    for species, outcome in sorted(by_species):
        print(
            "EXPORT_IRIS_BASELINE_SPECIES,species={species},outcome={outcome},n={n}".format(
                species=species,
                outcome=outcome,
                n=by_species[(species, outcome)],
            )
        )

    for line in export_rows:
        print(line)


if __name__ == "__main__":
    main()
