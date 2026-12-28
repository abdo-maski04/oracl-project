"""Analyse sans dependances. Les mesures d'origine sont en lecture seule."""
import argparse
import csv
import hashlib
import re
import sys
from decimal import Decimal, InvalidOperation
from pathlib import Path
from statistics import mean, median

BASE = Path(__file__).resolve().parents[1] / "preuves/03_optimisation/chrono_avant_index_VALIDE.txt"
SHA = "70e3f33a4906758810f3be2b3c1afe101753a02f6893922d88fb78ea15ef0ce0"
CASES = ("R1_GROS", "R1_TYP", "R2_1MOIS", "R2_12MOIS", "R3_3MOIS")
CLIENTS = {"51": CASES[0], "18404": CASES[1]}


def extract(data, rewrite=False, reference=None):
    text = data.decode("latin1")
    if re.search(r"(ORA|SP2|PLS)-\d+", text):
        raise ValueError("Erreur SQL dans la sortie")
    prefix = "R1_REWRITE" if rewrite else "MESURE"
    result = {key: {} for key in (CASES[:2] if rewrite else CASES)}
    for line in text.splitlines():
        line = line.strip()
        if line == "MESURE;cas;execution;ms;lignes;checksum":
            continue
        if not line.startswith(("MESURE;", "R1_REWRITE;")):
            continue
        kind, key, rep, ms, rows, total = line.split(";")
        if rewrite:
            key = CLIENTS.get(key)
        if kind != prefix or key not in result or rep not in "1 2 3 4 5".split() or rep in result[key]:
            raise ValueError("Cas, type ou repetition incorrect")
        try:
            duration, checksum = (Decimal(x.replace(",", ".")) for x in (ms, total))
        except InvalidOperation as exc:
            raise ValueError(f"{key} passage {rep} : valeur non numérique") from exc
        if not duration.is_finite() or duration < 0 or not checksum.is_finite():
            raise ValueError(f"{key} passage {rep} : mesure invalide")
        result[key][rep] = duration, int(rows), checksum
    for key, reps in result.items():
        checks = {v[1:] for v in reps.values()}
        if len(reps) != 5 or len(checks) != 1:
            raise ValueError(f"{key} incomplet ou instable")
        if reference and checks != {reference[key]["1"][1:]}:
            raise ValueError(f"{key} divergent de la reference")
    return result


def resolution_notes(group):
    return [f"{key} passage {rep} : {ms:.3f} ms sous la résolution du chronomètre"
            for key, series in group.items() for rep, (ms, _, _) in series.items() if ms.is_zero()]


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("--index", type=Path)
    cli.add_argument("--rewrite", type=Path)
    args = cli.parse_args()
    data = BASE.read_bytes()
    canonical = data.replace(b"\r\n", b"\n")
    if SHA not in {hashlib.sha256(v).hexdigest() for v in (canonical, canonical.replace(b"\n", b"\r\n"))}:
        raise ValueError("Reference modifiee")
    ref = extract(data)
    groups = {"avant": ref}
    if args.index:
        if args.index.read_bytes().replace(b"\r", b"") == data.replace(b"\r", b""):
            cli.error("La reference ne constitue pas une mesure apres index")
        groups["index"] = extract(args.index.read_bytes(), reference=ref)
    if args.rewrite:
        if not args.index:
            cli.error("--index requis avant --rewrite")
        groups["reecriture"] = extract(args.rewrite.read_bytes(), True, ref)
    writer = csv.writer(sys.stdout, delimiter=";", lineterminator="\n")
    header = "phase cas n lignes somme moyenne_ms mediane_ms min_ms max_ms gain_moy_pct_vs_avant gain_med_pct_vs_avant gain_med_pct_vs_index".split()
    if args.index:
        header += ["passages_sous_resolution", "qualite_temps"]
    writer.writerow(header)
    def times(stage, key):
        return [v[0] for v in groups[stage][key].values()]
    for stage, group in groups.items():
        for key, reps in group.items():
            values = times(stage, key)
            zeros = [rep for rep, (ms, _, _) in reps.items() if ms.is_zero()]
            for note in resolution_notes({key: reps}):
                print(f"{stage} - {note} (valeur brute conservée)", file=sys.stderr)
            def gain(stat, base):
                if base == stage or stage == "avant":
                    return ""
                baseline = times(base, key)
                if zeros or any(ms.is_zero() for ms in baseline):
                    return ""
                return round(100 * (1 - stat(values) / stat(baseline)), 2)
            row = [stage, key, len(values), *reps["1"][1:], mean(values),
                             median(values), min(values), max(values), gain(mean, "avant"),
                             gain(median, "avant"), gain(median, "index")]
            if args.index:
                row.extend([",".join(zeros), "BRUT - SOUS RESOLUTION" if zeros else ""])
            writer.writerow(row)


if __name__ == "__main__":
    main()
