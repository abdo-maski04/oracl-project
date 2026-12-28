"""Tests unitaires isolés. Aucune connexion Oracle ni preuve de campagne."""
import os
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path
import campagne as c


class OracleConnection(unittest.TestCase):
    def test_local_default(self):
        with patch.dict(os.environ, {}, clear=True):
            self.assertEqual(c.oracle_connection(c.OWNER), "APP_OWNER1@//127.0.0.1:1521/orcl")
            os.environ["ORACLE_HOST"] = "  "
            self.assertEqual(c.oracle_connection(c.OWNER), "APP_OWNER1@//127.0.0.1:1521/orcl")

    def test_configured_host(self):
        for host in ("192.0.2.10", "pc-labo.example.test", "localhost", "PC1"):
            with self.subTest(host=host), patch.dict(os.environ, ORACLE_HOST=" " + host + " "):
                for account in (c.OWNER, "APP_REPORTING", "APP_OPERATEUR"):
                    self.assertEqual(c.oracle_connection(account), f"{account}@//{host}:1521/orcl")

    def test_sysdba_ignores_host(self):
        with patch.dict(os.environ, ORACLE_HOST="remote.example.test"):
            self.assertEqual(c.oracle_connection(c.DBA), "/ as sysdba")

    def test_reject_invalid_hosts(self):
        for value in ("//pc", "pc:1521", "pc/orcl", "user@pc", "pc 1", "pc..lab", "999.0.0.1"):
            with self.subTest(value=value), patch.dict(os.environ, ORACLE_HOST=value):
                with self.assertRaisesRegex(ValueError, "ORACLE_HOST"):
                    c.oracle_connection(c.OWNER)


class Campaign(unittest.TestCase):
    def test_scripts(self):
        for step, (_, account, _, _) in c.PHASES.items():
            with self.subTest(step=step):
                sql = c.render(step, Path("test.lst"))
                self.assertIn("user <> '"+account+"'", sql)
                self.assertNotIn("@@", sql)
                self.assertEqual(sql.lower().count("spool test.lst create"), 1)
                self.assertTrue(sql.strip().endswith("exit success rollback"))
                if account == c.DBA or step == "installation":
                    self.assertEqual(sql.count("set transaction read only;"), 1)
                    self.assertNotRegex(sql, r"(?im)^\s*(insert|delete|update|grant|alter|create)\b")

    def test_protected(self):
        self.assertFalse(any("chargement" in name or "incident" in name or "restauration" in name
                             for _, _, _, scripts in c.PHASES.values() for name in scripts))
        for step in ("avant", "apres", "reecriture"):
            with patch.object(c,"history",return_value={}), self.assertRaises(ValueError):
                c.run(step, "unit")

    def test_reject_errors(self):
        with tempfile.TemporaryDirectory() as td:
            log = Path(td)/"unit.lst"
            for sample in ("", "ORA-00942", "SP2-0310", "PLS-00201", "FIN_PHASE_reseau"):
                log.write_text(sample)
                with self.assertRaises(ValueError):
                    c.validate("reseau", log)

    def test_bad_role(self):
        with tempfile.TemporaryDirectory() as td:
            log = Path(td)/"unit.lst"
            log.write_text("SESSION_OK;reporting;APP_REPORTING;test\nFIN_PHASE_reporting")
            with self.assertRaises(ValueError):
                c.validate("reporting", log)

    def test_order(self):
        self.assertEqual(c.PHASES["apres"][2], ("avant",))
        self.assertEqual(c.PHASES["reecriture"][2], ("avant","apres"))



    def test_comparison_in_temporary_directory(self):
        # Parsing uniquement. Donnees de test en dossier temporaire, hors preuves.
        import csv
        from analyser import extract, BASE
        ref = extract(BASE.read_bytes())
        bench, reads, rewrite = [], [], []
        for i, (key, runs) in enumerate(ref.items(), 1):
            for run, (ms, size, total) in runs.items():
                bench.append(f"MESURE;{key};{run};{ms};{size};{total}")
                reads.append(f"LECTURES;{i};{run};{i};{size};{total}")
                if i < 3:
                    client = (51, 18404)[i-1]
                    rewrite.append(f"R1_REWRITE;{client};{run};{ms};{size};{total}")
        with tempfile.TemporaryDirectory() as folder:
            logs = {}
            for name,flag in (("avant","NON"),("apres","OUI"),("reecriture","")):
                logs[name] = Path(folder)/(name+".lst")
                rows = ["Plan hash value: 1"]*(5 if flag else 2)
                if flag:
                    rows += reads + ["INSERT_10000_COMMANDES;ms=1;index_present="+flag]*5
                if name == "apres":
                    rows += bench
                if not flag:
                    rows += rewrite
                logs[name].write_text("\n".join(rows))
            c.compare(logs,Path(folder)/"unit")
            with (Path(folder)/"unit_temps.csv").open() as f:
                records = list(csv.DictReader(f,delimiter=";"))
            self.assertEqual(len(records),12)
            self.assertEqual(float(records[-1]["gain_med_pct_vs_avant"]),0)
            self.assertEqual(c.readings("\n".join(reads))["R3_3MOIS"],5)
            self.assertIsNone(c.readings("LECTURES_INDISPONIBLES;-942"))
            with self.assertRaises(ValueError):
                c.readings("\n".join(reads[1:]))


    def test_recovery_math(self):
        import sys
        sys.path.insert(0, str(c.ROOT / 'backup'))
        from mesurer_reprise import compute, FIELDS
        r = dict(zip(FIELDS, ['2000-01-01T00:00:00+00:00','2000-01-01T00:01:00+00:00',
                              '2000-01-01T00:01:30+00:00', 2, 1, 6, 3, 0, 0, 0]))
        self.assertEqual(compute(r), dict(delai_reprise_s=30, fenetre_perte_s=60,
                                          commandes_perdues=1, lignes_perdues=3))
        for field, value in [('retour', r['t0']), ('ecarts_t0', 1), ('orphelines', 1),
                             ('contraintes_invalides', 1), ('lignes_retrouvees', 7)]:
            with self.assertRaises(ValueError):
                compute(dict(r, **{field:value}))


if __name__ == "__main__":
    unittest.main(verbosity=2)
