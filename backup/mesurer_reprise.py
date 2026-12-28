"""Calcul à partir des seuls relevés de l'exercice autorisé, sans accès Oracle."""
from datetime import datetime
from pathlib import Path
import argparse
import csv

FIELDS = ("t0", "incident", "retour", "commandes_t1", "commandes_retrouvees",
          "lignes_t1", "lignes_retrouvees", "ecarts_t0", "orphelines", "contraintes_invalides")


def compute(row):
    times = [datetime.fromisoformat(row[k]) for k in FIELDS[:3]]
    if any(t.utcoffset() is None for t in times) or not times[0] < times[1] < times[2]:
        raise ValueError("Horodatages ISO avec fuseau requis : T0 < incident < retour")
    commands, found, lines, recovered, diff, orphan, invalid = [int(row[k]) for k in FIELDS[3:]]
    if not (0 <= found <= commands and 0 <= recovered <= lines):
        raise ValueError("Comptages de témoins incohérents")
    if diff or orphan or invalid:
        raise ValueError("Intégrité non validée, retour de service non confirmé")
    return dict(delai_reprise_s=(times[2]-times[1]).total_seconds(),
                fenetre_perte_s=(times[1]-times[0]).total_seconds(),
                commandes_perdues=commands-found, lignes_perdues=lines-recovered)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("releve", type=Path)
    args = parser.parse_args()
    with args.releve.open(encoding="utf-8-sig", newline="") as f:
        records = list(csv.DictReader(f, delimiter=";"))
    if len(records) != 1 or set(records[0]) != set(FIELDS):
        parser.error("Une ligne de mesures réelles au format du modèle est nécessaire")
    try:
        result = compute(records[0])
    except (ValueError, TypeError) as error:
        parser.error(str(error))
    folder = Path(__file__).resolve().parents[1] / "preuves/05_reprise"
    out = folder / ("reprise_" + datetime.now().strftime("%Y%m%d_%H%M%S_%f") + ".csv")
    with out.open("x", encoding="utf8", newline="") as f:
        report = {**records[0], **result}
        writer = csv.DictWriter(f, fieldnames=report.keys(), delimiter=";")
        writer.writeheader()
        writer.writerow(report)
    print(out.name)
