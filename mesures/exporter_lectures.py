"""Extraire 25 mesures reelles d'un spool, sans connexion Oracle."""
import argparse
import csv
import re
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("journal", type=Path)
parser.add_argument("csv", type=Path)
a = parser.parse_args()
s = a.journal.read_bytes().decode("latin1")
if re.search(r"(?:ORA|PLS|SP2|TNS)-[0-9]+|LECTURES_INDISPONIBLES", s):
    parser.error("Erreur SQL ou compteurs indisponibles : lectures NON TESTEES")
rows = re.findall(r"^\s*LECTURES;([1-5]);([1-5]);([0-9]+);([0-9]+);(-?[0-9.,]+)\s*$", s, re.M)
if len(rows) != 25 or {(x[0],x[1]) for x in rows} != {(str(i),str(j)) for i in range(1,6) for j in range(1,6)}:
    parser.error("25 couples scenario/repetition distincts requis")
with a.csv.open("x", encoding="utf8", newline="") as f:
    w = csv.writer(f, delimiter=";")
    w.writerow(("scenario","repetition","lectures_logiques","lignes","somme"))
    w.writerows(rows)
print(a.csv)
