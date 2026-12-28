"""Comparer seulement les relevés validés d'une même campagne."""
import csv
import re
import subprocess
import sys
from decimal import Decimal
from pathlib import Path
from statistics import median, mean
from analyser import BASE, CASES, extract
from cout import timings


def readings(text):
    if re.search(r"(?m)^LECTURES_INDISPONIBLES;(-942|-1031|100)\s*$", text):
        return None
    reference = extract(BASE.read_bytes())
    rows = {name: {} for name in CASES}
    for line in text.splitlines():
        if not line.startswith("LECTURES;"):
            continue
        _, case, run, count, size, total = line.strip().split(";")
        if case not in {"1", "2", "3", "4", "5"}:
            raise ValueError("Scénario inconnu")
        key = CASES[int(case)-1]
        if (run not in reference[key] or run in rows[key] or int(count) < 0
                or (int(size), Decimal(total.replace(",", "."))) != reference[key][run][1:]):
            raise ValueError("Lectures incompatibles avec la référence")
        rows[key][run] = int(count)
    if any(len(group) != 5 for group in rows.values()):
        raise ValueError("Lectures incomplètes")
    return {name: median(series.values()) for name, series in rows.items()}


def plans(text, n):
    values = re.findall(r"Plan hash value:\s*(\d+)", text, re.I)
    if len(values) != n:
        raise ValueError("Plans incomplets")
    return values


def compare(paths, prefix):
    args = [sys.executable, str(Path(__file__).with_name("analyser.py")), "--index", str(paths["apres"])]
    if "reecriture" in paths:
        args.extend(["--rewrite", str(paths["reecriture"])])
    csv_text = subprocess.check_output(args, text=True)
    logs = {stage: source.read_bytes().decode("latin1") for stage, source in paths.items()}
    ids = {stage: plans(log, 2 if stage=="reecriture" else 5) for stage, log in logs.items()}
    reads = [readings(logs[key]) for key in ("avant", "apres")]
    durations = [timings(paths[key], flag) for key, flag in (("avant","NON"), ("apres","OUI"))]
    output = prefix.with_name(prefix.name+"_temps.csv")
    with output.open("x", encoding="utf8", newline="") as dest:
        dest.write(csv_text)
    with prefix.with_name(prefix.name+"_plans.csv").open("x",encoding="utf8",newline="") as dest:
        writer = csv.writer(dest, delimiter=";")
        writer.writerow("scenario plan_avant plan_index plan_recrit changement_index lectures_med_avant lectures_med_index gain_lectures_pct".split())
        for i, key in enumerate(CASES):
            a, b = (v[key] if v else None for v in reads)
            gain = round(100*(a-b)/a, 2) if a and b is not None else ""
            rewrite = ids["reecriture"][i] if "reecriture" in ids and i < 2 else ""
            writer.writerow([key, ids["avant"][i], ids["apres"][i], rewrite,
                             ids["avant"][i] != ids["apres"][i],
                             a if a is not None else "NON TESTÉ", b if b is not None else "NON TESTÉ", gain])
    with prefix.with_name(prefix.name+"_insertions.csv").open("x",encoding="utf8",newline="") as dest:
        writer = csv.writer(dest,delimiter=";")
        writer.writerow(["statistique","sans_ms","avec_ms","surcout_pct"])
        for label, fn in (("moyenne",mean),("mediane",median)):
            a,b = map(fn,durations)
            writer.writerow([label,a,b,round(100*(b/a-1),2)])
    print("Comparaison écrite :",output)
