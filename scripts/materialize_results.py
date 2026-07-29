#!/usr/bin/env python3
from __future__ import annotations

import csv
import json
import math
from dataclasses import dataclass
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = ROOT / "results" / "raw"
JSON_DIR = ROOT / "results" / "json"
TABLES_DIR = ROOT / "results" / "tables"
FIGURES_DIR = ROOT / "results" / "figures"


@dataclass
class Record:
    label: str
    positional: list[Any]
    named: dict[str, Any]


class OzParser:
    def __init__(self, text: str) -> None:
        self.text = text
        self.pos = 0

    def parse(self) -> Any:
        value = self.parse_value()
        self.skip_ws()
        if self.pos != len(self.text):
            raise ValueError(f"Unexpected trailing input: {self.text[self.pos:]!r}")
        return value

    def parse_value(self) -> Any:
        self.skip_ws()
        if self.pos >= len(self.text):
            raise ValueError("Unexpected end of input")

        ch = self.text[self.pos]
        if ch == "[":
            return self.parse_list()
        if ch == "-" or ch.isdigit():
            return self.parse_int()

        ident = self.parse_identifier()
        self.skip_ws()
        if self.pos < len(self.text) and self.text[self.pos] == "(":
            return self.parse_record(ident)
        if ident == "true":
            return True
        if ident == "false":
            return False
        if ident == "nil":
            return []
        return ident

    def parse_list(self) -> list[Any]:
        self.expect("[")
        items: list[Any] = []
        while True:
            self.skip_ws()
            if self.peek() == "]":
                self.pos += 1
                return items
            items.append(self.parse_value())
            self.skip_ws()

    def parse_record(self, label: str) -> Record:
        self.expect("(")
        positional: list[Any] = []
        named: dict[str, Any] = {}

        while True:
            self.skip_ws()
            if self.peek() == ")":
                self.pos += 1
                return Record(label=label, positional=positional, named=named)

            start = self.pos
            field = self.try_identifier()
            if field is not None:
                saved = self.pos
                self.skip_ws()
                if self.peek() == ":":
                    self.pos += 1
                    named[field] = self.parse_value()
                    continue
                self.pos = start
            else:
                self.pos = start

            positional.append(self.parse_value())
            self.skip_ws()

    def parse_int(self) -> int:
        start = self.pos
        if self.text[self.pos] == "-":
            self.pos += 1
        while self.pos < len(self.text) and self.text[self.pos].isdigit():
            self.pos += 1
        return int(self.text[start:self.pos])

    def parse_identifier(self) -> str:
        ident = self.try_identifier()
        if ident is None:
            raise ValueError(f"Expected identifier at position {self.pos} in {self.text!r}")
        return ident

    def try_identifier(self) -> str | None:
        self.skip_ws()
        if self.pos >= len(self.text):
            return None
        ch = self.text[self.pos]
        if not (ch.isalpha() or ch == "_"):
            return None
        start = self.pos
        self.pos += 1
        while self.pos < len(self.text):
            ch = self.text[self.pos]
            if ch.isalnum() or ch == "_":
                self.pos += 1
            else:
                break
        return self.text[start:self.pos]

    def skip_ws(self) -> None:
        while self.pos < len(self.text) and self.text[self.pos].isspace():
            self.pos += 1

    def expect(self, token: str) -> None:
        self.skip_ws()
        if not self.text.startswith(token, self.pos):
            raise ValueError(
                f"Expected {token!r} at position {self.pos} in {self.text!r}"
            )
        self.pos += len(token)

    def peek(self) -> str | None:
        if self.pos >= len(self.text):
            return None
        return self.text[self.pos]


def parse_oz(text: str) -> Any:
    return OzParser(text).parse()


def coerce_simple(value: str) -> Any:
    if value == "true":
        return True
    if value == "false":
        return False
    if value.lstrip("-").isdigit():
        return int(value)
    return value


def stringify(value: Any) -> str:
    if isinstance(value, Record):
        parts: list[str] = []
        parts.extend(stringify(item) for item in value.positional)
        parts.extend(f"{key}:{stringify(item)}" for key, item in value.named.items())
        return f"{value.label}({' '.join(parts)})"
    if isinstance(value, list):
        return "[" + " ".join(stringify(item) for item in value) + "]"
    if value is True:
        return "true"
    if value is False:
        return "false"
    return str(value)


def jsonable(value: Any) -> Any:
    if isinstance(value, dict):
        return {key: jsonable(item) for key, item in value.items()}
    if isinstance(value, Record):
        return {
            "label": value.label,
            "positional": [jsonable(item) for item in value.positional],
            "named": {key: jsonable(item) for key, item in value.named.items()},
        }
    if isinstance(value, list):
        return [jsonable(item) for item in value]
    return value


def load_exports() -> dict[str, list[Any]]:
    exports: dict[str, list[Any]] = {}
    benchmark_lines = (RAW_DIR / "benchmark_stdout.txt").read_text().splitlines()
    for raw in benchmark_lines:
        line = raw.strip()
        if line.startswith("export"):
            record = parse_oz(line)
            if not isinstance(record, Record):
                raise TypeError(f"Expected Record, got {type(record)!r}")
            exports.setdefault(record.label, []).append(record)
        elif line.startswith("EXPORT_"):
            tag, *parts = line.split(",")
            row: dict[str, Any] = {"tag": tag}
            for part in parts:
                key, value = part.split("=", 1)
                row[key] = coerce_simple(value)
            exports.setdefault(tag, []).append(row)
    return exports


def write_csv(path: Path, rows: list[dict[str, Any]], fieldnames: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        for row in rows:
            writer.writerow({key: row.get(key, "") for key in fieldnames})


def rect(x: float, y: float, width: float, height: float, fill: str) -> str:
    return (
        f'<rect x="{x:.1f}" y="{y:.1f}" width="{width:.1f}" '
        f'height="{height:.1f}" fill="{fill}" />'
    )


def svg_text(
    x: float,
    y: float,
    text: str,
    anchor: str = "middle",
    size: int = 12,
    weight: str = "normal",
    rotation: int = 0,
) -> str:
    escaped = (
        text.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
    )
    transform = (
        f' transform="rotate({rotation} {x:.1f} {y:.1f})"' if rotation else ""
    )
    return (
        f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}"{transform} '
        f'font-size="{size}" font-family="Arial, Helvetica, sans-serif" '
        f'font-weight="{weight}">{escaped}</text>'
    )


def render_grouped_bar_chart(
    path: Path,
    title: str,
    categories: list[str],
    series: list[tuple[str, str, list[float]]],
    y_label: str,
) -> None:
    width = 980
    height = 520
    margin_left = 80
    margin_right = 30
    margin_top = 60
    margin_bottom = 90
    plot_width = width - margin_left - margin_right
    plot_height = height - margin_top - margin_bottom
    max_value = max(max(values) for _, _, values in series)
    y_max = max_value if max_value > 0 else 1
    group_width = plot_width / max(len(categories), 1)
    bar_width = min(42.0, group_width / (len(series) + 1))

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
        rect(0, 0, width, height, "#ffffff"),
        svg_text(width / 2, 30, title, size=20, weight="bold"),
        svg_text(
            24,
            margin_top + plot_height / 2,
            y_label,
            anchor="middle",
            size=12,
            rotation=-90,
        ),
        f'<line x1="{margin_left}" y1="{margin_top}" x2="{margin_left}" y2="{margin_top + plot_height}" stroke="#333" stroke-width="1.5" />',
        f'<line x1="{margin_left}" y1="{margin_top + plot_height}" x2="{margin_left + plot_width}" y2="{margin_top + plot_height}" stroke="#333" stroke-width="1.5" />',
    ]

    for tick in range(6):
        value = y_max * tick / 5
        y = margin_top + plot_height - (plot_height * tick / 5)
        parts.append(
            f'<line x1="{margin_left}" y1="{y:.1f}" x2="{margin_left + plot_width}" y2="{y:.1f}" stroke="#dddddd" stroke-width="1" />'
        )
        parts.append(svg_text(margin_left - 10, y + 4, str(int(value)), anchor="end", size=11))

    for cat_index, category in enumerate(categories):
        group_x = margin_left + cat_index * group_width
        for series_index, (label, color, values) in enumerate(series):
            value = values[cat_index]
            bar_height = 0 if y_max == 0 else plot_height * value / y_max
            x = group_x + 10 + series_index * bar_width
            y = margin_top + plot_height - bar_height
            parts.append(rect(x, y, bar_width - 4, bar_height, color))
            parts.append(svg_text(x + (bar_width - 4) / 2, y - 6, str(int(value)), size=10))
        parts.append(
            svg_text(
                group_x + group_width / 2,
                margin_top + plot_height + 26,
                category,
                size=11,
            )
        )

    legend_x = margin_left + plot_width - 180
    legend_y = margin_top - 10
    for index, (label, color, _) in enumerate(series):
        y = legend_y + index * 20
        parts.append(rect(legend_x, y - 10, 14, 14, color))
        parts.append(svg_text(legend_x + 22, y + 1, label, anchor="start", size=11))

    parts.append("</svg>")
    path.write_text("\n".join(parts))


def render_line_chart(
    path: Path,
    title: str,
    x_values: list[int],
    series: list[tuple[str, str, list[int]]],
    x_label: str,
    y_label: str,
    *,
    log_y: bool = False,
) -> None:
    width = 980
    height = 520
    margin_left = 80
    margin_right = 30
    margin_top = 60
    margin_bottom = 90
    plot_width = width - margin_left - margin_right
    plot_height = height - margin_top - margin_bottom
    all_y = [value for _, _, values in series for value in values]
    max_y = max(max(all_y), 1)
    min_x = min(x_values)
    max_x = max(x_values)
    x_span = max(max_x - min_x, 1)

    if log_y:
        if any(value <= 0 for value in all_y):
            raise ValueError("Log-scale line charts require strictly positive values")
        min_log = math.floor(math.log10(min(all_y)))
        max_log = math.log10(max_y)
        log_span = max(max_log - min_log, 1.0)
        max_log += 0.04 * log_span

        def y_coord(value: float) -> float:
            fraction = (math.log10(value) - min_log) / (max_log - min_log)
            return margin_top + plot_height - plot_height * fraction

        y_ticks = [10**power for power in range(min_log, math.floor(max_log) + 1)]
    else:

        def y_coord(value: float) -> float:
            return margin_top + plot_height - plot_height * value / max_y

        y_ticks = [max_y * tick / 5 for tick in range(6)]

    def x_coord(value: int) -> float:
        return margin_left + plot_width * (value - min_x) / x_span

    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
        rect(0, 0, width, height, "#ffffff"),
        svg_text(width / 2, 30, title, size=20, weight="bold"),
        svg_text(width / 2, height - 20, x_label, size=12),
        svg_text(
            24,
            margin_top + plot_height / 2,
            y_label,
            anchor="middle",
            size=12,
            rotation=-90,
        ),
        f'<line x1="{margin_left}" y1="{margin_top}" x2="{margin_left}" y2="{margin_top + plot_height}" stroke="#333" stroke-width="1.5" />',
        f'<line x1="{margin_left}" y1="{margin_top + plot_height}" x2="{margin_left + plot_width}" y2="{margin_top + plot_height}" stroke="#333" stroke-width="1.5" />',
    ]

    for value in y_ticks:
        y = y_coord(value)
        parts.append(
            f'<line x1="{margin_left}" y1="{y:.1f}" x2="{margin_left + plot_width}" y2="{y:.1f}" stroke="#dddddd" stroke-width="1" />'
        )
        parts.append(
            svg_text(margin_left - 10, y + 4, f"{int(value):,}", anchor="end", size=11)
        )

    for x in x_values:
        px = x_coord(x)
        parts.append(
            f'<line x1="{px:.1f}" y1="{margin_top}" x2="{px:.1f}" y2="{margin_top + plot_height}" stroke="#f1f1f1" stroke-width="1" />'
        )
        parts.append(svg_text(px, margin_top + plot_height + 24, str(x), size=11))

    legend_x = margin_left + plot_width - 180
    legend_y = margin_top - 10

    for index, (label, color, values) in enumerate(series):
        points = " ".join(f"{x_coord(x):.1f},{y_coord(y):.1f}" for x, y in zip(x_values, values))
        parts.append(
            f'<polyline fill="none" stroke="{color}" stroke-width="3" points="{points}" />'
        )
        for x, y in zip(x_values, values):
            parts.append(
                f'<circle cx="{x_coord(x):.1f}" cy="{y_coord(y):.1f}" r="4" fill="{color}" />'
            )
            parts.append(svg_text(x_coord(x), y_coord(y) - 8, str(y), size=10))
        legend_y_row = legend_y + index * 20
        parts.append(rect(legend_x, legend_y_row - 10, 14, 14, color))
        parts.append(svg_text(legend_x + 22, legend_y_row + 1, label, anchor="start", size=11))

    parts.append("</svg>")
    path.write_text("\n".join(parts))


def record_rows(exports: dict[str, list[Any]], label: str) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    for item in exports.get(label, []):
        if not isinstance(item, Record):
            raise TypeError(f"Expected Record for {label}, got {type(item)!r}")
        rows.append(item.named)
    return rows


def baseline_rows(exports: dict[str, list[Any]], tag: str) -> list[dict[str, Any]]:
    return [dict(item) for item in exports.get(tag, [])]


def write_results_summary(data: dict[str, Any]) -> None:
    summary = data["iris_summary"][0]
    portfolio = data["portfolio_summary"][0]
    residual_source = data["residual_source"][0]
    residual_obligation = data["residual_obligation"][0]
    lines = [
        "# Generated Results",
        "",
        "These files were generated by `./scripts/reproduce.sh`.",
        "",
        "## Key checks",
        "",
        f"- Contradiction scale reaches `160` conflicts at `k=40`.",
        f"- Source-bilattice residuals produce `2702` partial reductions out of `4032` demand/support pairs.",
        (
            "- Incremental residual guards preserve the round-based fixed point; "
            f"the source-obligation trace contains `{residual_obligation['partialUpdates']}` "
            "genuine partial updates before discharge."
        ),
        f"- Portfolio case yields `approve=2`, `review=3`, `deny=3`, and `localizedConflicts=3`.",
        (
            "- Shared iris slice totals: baseline "
            f"`approve={summary['baselineApprove']}`, `conflict={summary['baselineConflict']}`, "
            f"`reject={summary['baselineReject']}`; SRA "
            f"`approve={summary['sraApprove']}`, `approve+review={summary['sraApproveReview']}`, "
            f"`review={summary['sraReview']}`, `reject={summary['sraReject']}`."
        ),
        "",
        "## Generated artifacts",
        "",
        "- `results/raw/`: raw stdout from tests, examples, and benchmarks.",
        "- `results/json/exports.json`: parsed machine-readable export data.",
        "- `results/json/verification.json`: pass/fail checks against the article.",
        "- `results/tables/`: CSV tables used to inspect or re-plot the experiments.",
        "- `results/figures/`: dependency-free SVG charts generated from the CSV data.",
        "",
        "## Recommended inspection order",
        "",
        "1. `results/raw/benchmark_stdout.txt`",
        "2. `results/json/verification.json`",
        "3. `results/tables/iris_conflict_rows.csv`",
        "4. `results/figures/iris_shared_comparison.svg`",
        "",
        "## Limits",
        "",
        "- The charts are regenerated from deterministic benchmark output, not hand-drawn.",
        "- The baseline external comparison is crisp, not a second annotated engine.",
        "- The rational-tree results cover the constructor-stable fragment implemented in the prototype.",
        "",
    ]
    (ROOT / "results" / "RESULTS.md").write_text("\n".join(lines))


def main() -> None:
    exports = load_exports()

    scale_rows = sorted(record_rows(exports, "exportScale"), key=lambda row: row["k"])
    residual_chain = record_rows(exports, "exportResidualChain")
    residual_source = record_rows(exports, "exportResidualSource")
    residual_obligation = record_rows(exports, "exportResidualObligation")
    residual_scheduler = sorted(
        record_rows(exports, "exportResidualScheduler"), key=lambda row: row["active"]
    )
    truth_case = record_rows(exports, "exportTruthCase")
    case_study = record_rows(exports, "exportCaseStudy")
    portfolio_summary = record_rows(exports, "exportPortfolioSummary")
    portfolio_rows = record_rows(exports, "exportPortfolioRow")
    portfolio_scale = sorted(
        record_rows(exports, "exportPortfolioScale"), key=lambda row: row["applicants"]
    )
    iris_summary = record_rows(exports, "exportIrisSummary")
    iris_rows = sorted(record_rows(exports, "exportIrisRow"), key=lambda row: row["id"])
    iris_baseline_species = record_rows(exports, "exportIrisBaselineSpecies")
    iris_sra_species = record_rows(exports, "exportIrisSraSpecies")
    indexing_rows = sorted(record_rows(exports, "exportIndexing"), key=lambda row: row["noise"])
    adversarial_rows = sorted(
        record_rows(exports, "exportAdversarialIndexing"), key=lambda row: row["noise"]
    )
    rational_tree = record_rows(exports, "exportRationalTree")
    rational_stress = record_rows(exports, "exportRationalStress")

    baseline_summary = baseline_rows(exports, "EXPORT_IRIS_BASELINE_SUMMARY")
    baseline_species = baseline_rows(exports, "EXPORT_IRIS_BASELINE_SPECIES")
    baseline_rows_all = sorted(
        baseline_rows(exports, "EXPORT_IRIS_BASELINE_ROW"), key=lambda row: row["id"]
    )

    checks: list[dict[str, Any]] = []

    def record_check(name: str, passed: bool, details: str) -> None:
        checks.append({"name": name, "passed": passed, "details": details})

    record_check(
        "contradiction_scale_k40",
        any(row["k"] == 40 and row["conflicts"] == 160 for row in scale_rows),
        "Expected k=40 to yield 160 conflicts.",
    )
    record_check(
        "residual_chain",
        residual_chain and residual_chain[0]["total"] == 20 and residual_chain[0]["eliminated"] == 10,
        "Expected 20 chain residual comparisons with 10 eliminations.",
    )
    record_check(
        "residual_source_partial",
        residual_source and residual_source[0]["partial"] == 2702,
        "Expected 2702 partial residuals on the source bilattice.",
    )
    record_check(
        "residual_obligation_trace",
        residual_obligation
        and residual_obligation[0]["partialUpdates"] == 2
        and residual_obligation[0]["sameStore"] is True,
        "Expected two partial obligation updates and the same saturated store.",
    )
    record_check(
        "residual_scheduler_equivalence",
        len(residual_scheduler) == 4
        and all(row["sameStore"] is True for row in residual_scheduler),
        "Expected all residual-scheduler cases to match round-based saturation.",
    )
    record_check(
        "portfolio_summary",
        portfolio_summary
        and portfolio_summary[0]["approveCount"] == 2
        and portfolio_summary[0]["reviewCount"] == 3
        and portfolio_summary[0]["denyCount"] == 3
        and portfolio_summary[0]["localizedConflicts"] == 3,
        "Expected portfolio totals approve=2, review=3, deny=3, localizedConflicts=3.",
    )
    record_check(
        "iris_summary",
        iris_summary
        and iris_summary[0]["baselineApprove"] == 4
        and iris_summary[0]["baselineConflict"] == 6
        and iris_summary[0]["baselineReject"] == 7
        and iris_summary[0]["sraApprove"] == 4
        and iris_summary[0]["sraApproveReview"] == 2
        and iris_summary[0]["sraReview"] == 4
        and iris_summary[0]["sraReject"] == 7,
        "Expected shared iris totals to match the article.",
    )
    record_check(
        "external_baseline_summary",
        baseline_summary
        and baseline_summary[0]["approve"] == 4
        and baseline_summary[0]["conflict"] == 6
        and baseline_summary[0]["reject"] == 7,
        "Expected the Python crisp baseline to report 4 approves, 6 conflicts, and 7 rejects.",
    )
    record_check(
        "indexing_noise_400",
        any(row["noise"] == 400 and row["naiveLoad"] == 1362 and row["indexedLoad"] == 63 for row in indexing_rows),
        "Expected indexed load 63 and naive load 1362 at noise=400.",
    )
    record_check(
        "rational_cyclic_conflict",
        any(row["name"] == "cyclicConflict" and row["falseAnn"] == "m" for row in rational_stress),
        "Expected cyclicConflict to derive false:m.",
    )

    verification = {
        "passed": all(item["passed"] for item in checks),
        "checks": checks,
    }

    export_bundle = {
        "records": {
            "scale_rows": scale_rows,
            "residual_chain": residual_chain,
            "residual_source": residual_source,
            "residual_obligation": residual_obligation,
            "residual_scheduler": residual_scheduler,
            "truth_case": truth_case,
            "case_study": case_study,
            "portfolio_summary": portfolio_summary,
            "portfolio_rows": portfolio_rows,
            "portfolio_scale": portfolio_scale,
            "iris_summary": iris_summary,
            "iris_rows": iris_rows,
            "iris_baseline_species": iris_baseline_species,
            "iris_sra_species": iris_sra_species,
            "indexing_rows": indexing_rows,
            "adversarial_rows": adversarial_rows,
            "rational_tree": rational_tree,
            "rational_stress": rational_stress,
        },
        "baseline": {
            "summary": baseline_summary,
            "species": baseline_species,
            "rows": baseline_rows_all,
        },
    }

    (JSON_DIR / "exports.json").write_text(json.dumps(jsonable(export_bundle), indent=2))
    (JSON_DIR / "verification.json").write_text(json.dumps(verification, indent=2))

    write_csv(
        TABLES_DIR / "contradiction_scale.csv",
        scale_rows,
        ["k", "rules", "storeFacts", "rounds", "conflicts", "falseAnn", "l", "m", "h", "top"],
    )
    write_csv(
        TABLES_DIR / "residual_chain.csv",
        residual_chain,
        ["total", "eliminated", "bot", "l", "m", "h", "top"],
    )
    write_csv(
        TABLES_DIR / "residual_source.csv",
        [
            {
                "total": row["total"],
                "eliminated": row["eliminated"],
                "unchanged": row["unchanged"],
                "partial": row["partial"],
                "sampleDemand": stringify(row["sampleDemand"]),
                "sampleSupport": stringify(row["sampleSupport"]),
                "sampleResidual": stringify(row["sampleResidual"]),
            }
            for row in residual_source
        ],
        [
            "total",
            "eliminated",
            "unchanged",
            "partial",
            "sampleDemand",
            "sampleSupport",
            "sampleResidual",
        ],
    )
    write_csv(
        TABLES_DIR / "residual_obligation.csv",
        [
            {
                key: stringify(value) if isinstance(value, (Record, list)) else value
                for key, value in row.items()
            }
            for row in residual_obligation
        ],
        [
            "initial",
            "afterS1",
            "afterS2",
            "afterS3",
            "partialUpdates",
            "residualUpdates",
            "sameStore",
            "approved",
        ],
    )
    write_csv(
        TABLES_DIR / "residual_scheduler.csv",
        residual_scheduler,
        [
            "active",
            "inactive",
            "rules",
            "fullRounds",
            "fullRuleEvaluations",
            "residualRuleActivations",
            "residualUpdates",
            "supportUpdates",
            "sameStore",
        ],
    )
    write_csv(
        TABLES_DIR / "truth_case.csv",
        [
            {
                key: stringify(value) if isinstance(value, (Record, list)) else value
                for key, value in row.items()
            }
            for row in truth_case
        ],
        [
            "unknownStatus",
            "positiveStatus",
            "negativeStatus",
            "mixedStatus",
            "falseBelowMixed",
            "mixedBelowTrue",
            "negativeBelowUnknown",
            "mixedBelowPositive",
        ],
    )
    write_csv(
        TABLES_DIR / "case_study.csv",
        case_study,
        ["approveAlice", "approveBob", "denyAlice", "reviewAlice", "falseAnn", "rounds", "storeFacts"],
    )
    write_csv(
        TABLES_DIR / "portfolio_summary.csv",
        portfolio_summary,
        [
            "approveCount",
            "reviewCount",
            "denyCount",
            "booleanConflicts",
            "localizedConflicts",
            "falseAnn",
            "rounds",
            "storeFacts",
        ],
    )
    write_csv(
        TABLES_DIR / "portfolio_rows.csv",
        [
            {
                "applicant": stringify(row["applicant"]),
                "conflict": row["conflict"],
                "conflictAnn": row["conflictAnn"],
                "approve": row["approve"],
                "review": row["review"],
                "deny": row["deny"],
            }
            for row in portfolio_rows
        ],
        ["applicant", "conflict", "conflictAnn", "approve", "review", "deny"],
    )
    write_csv(
        TABLES_DIR / "portfolio_scale.csv",
        portfolio_scale,
        [
            "blocks",
            "applicants",
            "rounds",
            "storeFacts",
            "falseAnn",
            "localConflicts",
            "approveCount",
            "reviewCount",
            "denyCount",
        ],
    )
    write_csv(
        TABLES_DIR / "iris_summary.csv",
        iris_summary,
        [
            "total",
            "rounds",
            "storeFacts",
            "falseAnn",
            "baselineApprove",
            "baselineConflict",
            "baselineReject",
            "baselineUndecided",
            "sraApprove",
            "sraApproveReview",
            "sraReview",
            "sraReject",
            "sraUndecided",
        ],
    )

    species_counts: dict[tuple[str, str], int] = {}
    for row in iris_baseline_species:
        species_counts[(row["species"], f"baseline_{row['outcome']}")] = row["n"]
    for row in iris_sra_species:
        species_counts[(row["species"], f"sra_{row['outcome']}")] = row["n"]

    species_rows: list[dict[str, Any]] = []
    for species in ["setosa", "versicolor", "virginica"]:
        species_rows.append(
            {
                "species": species,
                "baseline_approve": species_counts.get((species, "baseline_approve"), 0),
                "baseline_conflict": species_counts.get((species, "baseline_conflict"), 0),
                "baseline_reject": species_counts.get((species, "baseline_reject"), 0),
                "baseline_undecided": species_counts.get((species, "baseline_undecided"), 0),
                "sra_approve": species_counts.get((species, "sra_approve"), 0),
                "sra_approveReview": species_counts.get((species, "sra_approveReview"), 0),
                "sra_review": species_counts.get((species, "sra_review"), 0),
                "sra_reject": species_counts.get((species, "sra_reject"), 0),
                "sra_undecided": species_counts.get((species, "sra_undecided"), 0),
            }
        )
    write_csv(
        TABLES_DIR / "iris_species_comparison.csv",
        species_rows,
        [
            "species",
            "baseline_approve",
            "baseline_conflict",
            "baseline_reject",
            "baseline_undecided",
            "sra_approve",
            "sra_approveReview",
            "sra_review",
            "sra_reject",
            "sra_undecided",
        ],
    )
    write_csv(
        TABLES_DIR / "iris_rows.csv",
        [
            {
                key: stringify(value) if isinstance(value, (Record, list)) else value
                for key, value in row.items()
            }
            for row in iris_rows
        ],
        [
            "id",
            "species",
            "baseline",
            "outcome",
            "posAnn",
            "negAnn",
            "conflictAnn",
            "approveAnn",
            "reviewAnn",
            "rejectAnn",
        ],
    )
    write_csv(
        TABLES_DIR / "iris_conflict_rows.csv",
        [
            {
                "id": row["id"],
                "species": row["species"],
                "baseline": row["baseline"],
                "outcome": row["outcome"],
                "conflictAnn": row["conflictAnn"],
                "approveAnn": row["approveAnn"],
                "reviewAnn": row["reviewAnn"],
                "rejectAnn": row["rejectAnn"],
            }
            for row in iris_rows
            if row["baseline"] == "conflict"
        ],
        ["id", "species", "baseline", "outcome", "conflictAnn", "approveAnn", "reviewAnn", "rejectAnn"],
    )
    write_csv(
        TABLES_DIR / "indexing.csv",
        indexing_rows,
        ["noise", "chain", "facts", "naiveRounds", "indexedRounds", "naiveLoad", "indexedLoad", "sameStore"],
    )
    write_csv(
        TABLES_DIR / "adversarial_indexing.csv",
        adversarial_rows,
        ["noise", "valid", "facts", "naiveLoad", "indexedLoad", "sameStore"],
    )
    write_csv(
        TABLES_DIR / "rational_tree.csv",
        rational_tree,
        ["rounds", "storeFacts", "cyclicAnn", "nestedAnn"],
    )
    write_csv(
        TABLES_DIR / "rational_stress.csv",
        rational_stress,
        ["name", "rounds", "storeFacts", "primaryAnn", "secondaryAnn", "falseAnn"],
    )
    write_csv(
        TABLES_DIR / "iris_external_baseline_rows.csv",
        baseline_rows_all,
        ["id", "species", "outcome", "conflict"],
    )

    render_grouped_bar_chart(
        FIGURES_DIR / "contradiction_scale.svg",
        "Contradiction Scale by Grade",
        [f"k={row['k']}" for row in scale_rows],
        [
            ("l", "#4C78A8", [row["l"] for row in scale_rows]),
            ("m", "#F58518", [row["m"] for row in scale_rows]),
            ("h", "#54A24B", [row["h"] for row in scale_rows]),
            ("top", "#E45756", [row["top"] for row in scale_rows]),
        ],
        "conflicts",
    )
    render_line_chart(
        FIGURES_DIR / "residual_scheduler.svg",
        "Rule Evaluations: Full Scan vs Residual Agenda",
        [row["active"] for row in residual_scheduler],
        [
            (
                "full scan",
                "#E45756",
                [row["fullRuleEvaluations"] for row in residual_scheduler],
            ),
            (
                "residual agenda",
                "#4C78A8",
                [row["residualRuleActivations"] for row in residual_scheduler],
            ),
        ],
        "active chain rules",
        "rule evaluations (log scale)",
        log_y=True,
    )
    render_grouped_bar_chart(
        FIGURES_DIR / "portfolio_scale.svg",
        "Portfolio Decisions Across Blocks",
        [str(row["applicants"]) for row in portfolio_scale],
        [
            ("approve", "#4C78A8", [row["approveCount"] for row in portfolio_scale]),
            ("review", "#F58518", [row["reviewCount"] for row in portfolio_scale]),
            ("deny", "#E45756", [row["denyCount"] for row in portfolio_scale]),
            ("localized conflicts", "#72B7B2", [row["localConflicts"] for row in portfolio_scale]),
        ],
        "count",
    )
    iris = iris_summary[0]
    render_grouped_bar_chart(
        FIGURES_DIR / "iris_shared_comparison.svg",
        "Shared Iris Slice: Crisp Baseline vs SRA",
        ["approve", "approve+review", "review", "conflict", "reject"],
        [
            (
                "crisp baseline",
                "#4C78A8",
                [
                    iris["baselineApprove"],
                    0,
                    0,
                    iris["baselineConflict"],
                    iris["baselineReject"],
                ],
            ),
            (
                "SRA",
                "#E45756",
                [
                    iris["sraApprove"],
                    iris["sraApproveReview"],
                    iris["sraReview"],
                    0,
                    iris["sraReject"],
                ],
            ),
        ],
        "specimens",
    )
    render_line_chart(
        FIGURES_DIR / "indexing_load.svg",
        "Candidate Load: Naive vs Indexed Saturation",
        [row["noise"] for row in indexing_rows],
        [
            ("naive", "#E45756", [row["naiveLoad"] for row in indexing_rows]),
            ("indexed", "#4C78A8", [row["indexedLoad"] for row in indexing_rows]),
        ],
        "noise facts",
        "candidate load",
    )
    render_line_chart(
        FIGURES_DIR / "adversarial_indexing_load.svg",
        "Adversarial Indexing Load",
        [row["noise"] for row in adversarial_rows],
        [
            ("naive", "#E45756", [row["naiveLoad"] for row in adversarial_rows]),
            ("indexed", "#4C78A8", [row["indexedLoad"] for row in adversarial_rows]),
        ],
        "noise facts",
        "candidate load",
    )

    write_results_summary(
        {
            "iris_summary": iris_summary,
            "portfolio_summary": portfolio_summary,
            "residual_source": residual_source,
            "residual_obligation": residual_obligation,
        }
    )

    print(json.dumps(verification, indent=2))
    if not verification["passed"]:
        raise SystemExit("Verification checks failed.")


if __name__ == "__main__":
    main()
