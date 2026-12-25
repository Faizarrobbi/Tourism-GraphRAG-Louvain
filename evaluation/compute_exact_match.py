"""Step 29.1: regenerate the required evaluation tables using recorded outputs.

Run from repository root: python evaluation/compute_exact_match.py
No API, Neo4j, or third-party packages are required.
"""
from pathlib import Path
from collections import defaultdict
import csv
import json
import re
import string
import unicodedata

ROOT = Path(__file__).resolve().parent.parent
INPUT = ROOT / "evaluation"
OUTPUT = ROOT / "results"
METHODS = ("baseline", "graphrag")


def normalize(text):
    """SQuAD-style normalization with Unicode punctuation support.

    Lowercase, delete ASCII/Unicode punctuation, remove English articles
    a/an/the, collapse whitespace. Never extract a short answer, translate,
    or remove other words. The original one gold answer per question remains.
    """
    text = text.lower()
    text = "".join(c for c in text if c not in string.punctuation and
                   not unicodedata.category(c).startswith("P"))
    text = re.sub(r"\b(a|an|the)\b", " ", text)
    return " ".join(text.split())


def exact_match(gold, prediction):
    return int(normalize(gold) == normalize(prediction))


def read_csv(path):
    with path.open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def write_csv(path, rows):
    if not rows:
        raise ValueError(f"No rows for {path}")
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def main():
    outputs = read_csv(INPUT / "evaluation_results.csv")
    usage = read_csv(INPUT / "token_usage.csv")
    raw_scores = read_csv(INPUT / "judge_scores.csv")
    reasons = json.loads((INPUT / "judge_rationales.json").read_text(encoding="utf-8"))
    assert len(outputs) == 5 and len({r["question_id"] for r in outputs}) == 5
    assert len(usage) == 15 and len(raw_scores) == 5
    scores_by_q = {r["question_id"]: r for r in raw_scores}
    tokens = {(r["question_id"], r["method"]): r for r in usage}
    assert len(tokens) == len(usage)
    assert len(scores_by_q) == len(raw_scores)
    per_question = []
    by_method = defaultdict(list)
    token_comparison = []
    for row in outputs:
        qid = row["question_id"]
        gold = row["ground_truth"]
        for method in METHODS:
            answer = row[f"{method}_answer"]
            score = float(row[f"{method}_judge_score"])
            assert score in (0, 1)
            actual = scores_by_q[qid]
            actual_scores = {actual["methodA"].lower(): float(actual["scoreA"]),
                             actual["methodB"].lower(): float(actual["scoreB"])}
            assert actual_scores[method] == score
            assert actual["judge_model"] == row["judge_model"]
            assert not actual["api_error"]
            t = tokens[(qid, method)]
            assert t["model"] == row["generator_model"]
            token_in, token_out, total = (int(t[k]) for k in
                                         ("prompt_tokens", "completion_tokens", "total_tokens"))
            assert token_in + token_out == total
            entry = {
                "question_id": qid,
                "scenario": row["type"],
                "question": row["question"],
                "configuration": method,
                "gold_answer": gold,
                "model_answer": answer,
                "normalized_gold": normalize(gold),
                "normalized_answer": normalize(answer),
                "em": exact_match(gold, answer),
                "judge_score": int(score),
                "judge_verdict": "benar" if score == 1 else "salah",
                "judge_reason": reasons[qid][method],
                "outcome": row[f"{method}_outcome"],
                "analysis_note": row[f"{method}_note"],
                "input_tokens": token_in,
                "output_tokens": token_out,
                "total_tokens": total,
                "generator_model": row["generator_model"],
                "judge_model": row["judge_model"],
            }
            per_question.append(entry)
            by_method[method].append(entry)
        a, b = per_question[-2:]
        token_comparison.append({
            "question_id": qid,
            "input_baseline": a["input_tokens"], "output_baseline": a["output_tokens"],
            "total_baseline": a["total_tokens"],
            "input_graphrag": b["input_tokens"], "output_graphrag": b["output_tokens"],
            "total_graphrag": b["total_tokens"],
            "overhead_pct": round((b["total_tokens"] - a["total_tokens"]) / a["total_tokens"] * 100, 2),
        })
    metrics = []
    for method in METHODS:
        rows = by_method[method]
        n = len(rows)
        em = sum(r["em"] for r in rows)
        correct = sum(r["judge_score"] for r in rows)
        metrics.append({"configuration": method, "n": n,
                        "exact_matches": em, "em_pct": round(em/n*100, 2),
                        "judge_correct": correct, "accuracy_pct": round(correct/n*100, 2)})
    fields = list(token_comparison[0])[1:-1]
    sums = {k: sum(r[k] for r in token_comparison) for k in fields}
    n = len(outputs)
    aggregate_overhead = round((sums["total_graphrag"] - sums["total_baseline"]) /
                               sums["total_baseline"] * 100, 2)
    token_comparison.append({"question_id": "Rata-rata",
                             **{k: round(v/n, 2) for k, v in sums.items()},
                             "overhead_pct": aggregate_overhead})
    token_comparison.append({"question_id": "Total", **sums,
                             "overhead_pct": aggregate_overhead})
    OUTPUT.mkdir(exist_ok=True)
    write_csv(OUTPUT / "per_question.csv", per_question)
    write_csv(OUTPUT / "metric_summary.csv", metrics)
    write_csv(OUTPUT / "token_comparison.csv", token_comparison)
    print("Exact Match and judge accuracy:")
    for m in metrics:
        print(f"{m['configuration']}: EM {m['exact_matches']}/{n} ({m['em_pct']:.2f}%), "
              f"accuracy {m['judge_correct']}/{n} ({m['accuracy_pct']:.2f}%)")
    print(f"Token generator: baseline={sums['total_baseline']}, graphrag={sums['total_graphrag']}, "
          f"overhead={aggregate_overhead:.2f}%")


if __name__ == "__main__":
    assert exact_match("Jakarta", " JAKARTA! ") == 1
    assert exact_match("Budaya", "Monumen Nasional termasuk kategori wisata budaya.") == 0
    assert exact_match("The city", "city…") == 1
    main()
