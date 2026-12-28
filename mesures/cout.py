"""Comparer deux vrais journaux du test 06."""
import re
import sys
from pathlib import Path
from statistics import mean, median
from decimal import Decimal


def timings(file, state):
    text = Path(file).read_bytes().decode("latin1")
    values = re.findall(r"INSERT_10000_COMMANDES;ms=([\d.,]+);index_present=(OUI|NON)", text)
    if len(values) != 5 or any(s != state for _, s in values) or re.search(r"(ORA|SP2|PLS)-\d+", text):
        raise ValueError(f"Sortie incomplete ou incorrecte, attendu {state}")
    numbers = [Decimal(ms.replace(",", ".")) for ms, _ in values]
    if min(numbers) <= 0:
        raise ValueError("Chronometre insuffisant")
    return numbers


if __name__ == "__main__":
    before, after = timings(sys.argv[1], "NON"), timings(sys.argv[2], "OUI")
    for fn in (mean, median):
        a, b = fn(before), fn(after)
        print(f"{fn.__name__}: sans {a} ms, avec {b} ms, surcout {100*(b/a-1):.2f}%")
