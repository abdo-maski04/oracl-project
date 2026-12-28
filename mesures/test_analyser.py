import csv
import io
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from decimal import Decimal
from pathlib import Path
from unittest.mock import patch
from analyser import BASE, extract, main, resolution_notes


class Reference(unittest.TestCase):
    def test_source(self):
        data = BASE.read_bytes()
        ref = extract(data)
        self.assertEqual(sum(map(len, ref.values())), 25)
        self.assertEqual([v["1"][1] for v in ref.values()], [20, 4, 30, 360, 10])

    def test_sous_resolution(self):
        ref = extract(BASE.read_bytes())
        sample = BASE.read_bytes().replace(b"R1_TYP;3;219.000", b"R1_TYP;3;0.000")
        series = extract(sample, reference=ref)
        self.assertEqual(series["R1_TYP"]["3"], (Decimal("0.000"), 4, Decimal("3352.56")))
        self.assertEqual(len(resolution_notes(series)), 1)
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "unit.lst"
            path.write_bytes(sample)
            out, err = io.StringIO(), io.StringIO()
            with patch.object(sys, "argv", ["analyser.py", "--index", str(path)]), \
                    redirect_stdout(out), redirect_stderr(err):
                main()
            self.assertIn("R1_TYP passage 3 : 0.000 ms sous la résolution", err.getvalue())
            row = next(r for r in csv.DictReader(io.StringIO(out.getvalue()), delimiter=";")
                       if r["phase"] == "index" and r["cas"] == "R1_TYP")
            self.assertEqual(row["min_ms"], "0.000")
            self.assertEqual(row["passages_sous_resolution"], "3")
            self.assertEqual(row["gain_moy_pct_vs_avant"], "")
            self.assertEqual(row["gain_med_pct_vs_avant"], "")

    def test_temps_invalides(self):
        for invalid in (b"-0.001", b"NaN", b"Infinity", b"illisible"):
            with self.subTest(ms=invalid), self.assertRaises(ValueError):
                extract(BASE.read_bytes().replace(b"219.000", invalid))

    def test_rejets(self):
        data = BASE.read_bytes()
        row = data.splitlines()[1]
        for invalid in [data.replace(row, b""), data+b"\n"+row,
                        data.replace(b"20689,94", b"0", 1), data+b"ORA-00942",
                        data.replace(b"20689,94", b"0")]:
            with self.assertRaises(ValueError):
                extract(invalid, reference=extract(data))


if __name__ == "__main__":
    unittest.main()
