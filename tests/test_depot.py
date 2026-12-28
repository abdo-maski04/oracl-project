"""Tests hors Oracle. Lancer python tests/test_depot.py depuis la racine."""
import re
import sqlite3
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROOF = ROOT / "preuves/03_optimisation"


def text(path):
    return (ROOT / path).read_text(encoding="utf-8-sig")


class Depot(unittest.TestCase):
    def test_moyenne_lignes(self):
        # Test de calcul hors Oracle, y compris les commandes sans ligne.
        sql = text("sql/04_verifications.sql").split("=== Moyenne de lignes par commande ===")[1].split(";")[0]
        self.assertEqual(sql.upper().count("SELECT COUNT(*)"), 2)
        db = sqlite3.connect(":memory:")
        self.addCleanup(db.close)
        db.executescript("CREATE TABLE commandes(id_commande INTEGER PRIMARY KEY);"
                         "CREATE TABLE lignes_commande(id_commande INTEGER);")
        self.assertEqual(db.execute(sql).fetchall(), [(None,)])
        db.execute("INSERT INTO commandes VALUES (1), (2)")
        self.assertEqual(db.execute(sql).fetchall(), [(0.0,)])
        db.execute("INSERT INTO lignes_commande VALUES (1), (1), (1)")
        self.assertEqual(db.execute(sql).fetchall(), [(1.5,)])
        db.execute("INSERT INTO lignes_commande VALUES (2), (2), (2)")
        self.assertEqual(db.execute(sql).fetchall(), [(3.0,)])

    def test_sql_includes(self):
        for folder in ("admin", "backup", "mesures", "sql", "tests"):
            for path in (ROOT / folder).glob("*.sql"):
                for include in re.findall(r"(?m)^@@(\S+)", text(path)):
                    self.assertTrue((path.parent / include).is_file(), include)

    def test_installation_readonly(self):
        sql = text("tests/etat_installation.sql")
        self.assertIn("set transaction read only;", sql.lower())
        for include in re.findall(r"(?m)^@@(\S+)", sql):
            sql += "\n" + text(Path("tests") / include)
        self.assertNotRegex(sql, r"(?im)^\s*(insert|update|delete|merge|drop|alter|create|truncate|commit|grant)\b")
        self.assertIn("APP_OWNER1", sql)
        names = re.findall(r"CONSTRAINT (\w+)", text("sql/01_schema.sql").upper())
        self.assertEqual(len(names), 15)
        for name in names:
            self.assertIn("'" + name + "'", sql)

    def test_protected_steps(self):
        for path in ("backup/02_incident_apres_export.sql", "backup/02b_incident_manuel.sql",
                     "backup/04_reconcilier_depuis_t0.sql", "01_INSTALLER_APPLICATION.sql",
                     "admin/creer_comptes_orcl19.sql", "sql/02_chargement.sql"):
            self.assertIn("exit failure rollback", text(path).splitlines()[:2], path)

    def test_reference(self):
        out = subprocess.check_output([sys.executable, "mesures/analyser.py"], cwd=ROOT, text=True)
        self.assertEqual(out.strip(), text(PROOF / "synthese_avant.csv").strip())
        self.assertEqual(len(out.splitlines()), 6)

    def test_scenarios(self):
        for prefix, count in (("01", 5), ("03", 5), ("04", 2)):
            sql = text(next((ROOT / "mesures").glob(prefix + "_*.sql")))
            plans = re.findall(r"EXPLAIN PLAN SET STATEMENT_ID='([^']+)'", sql)
            self.assertEqual(len(set(plans)), count)
            self.assertEqual(plans, re.findall(r"DBMS_XPLAN.DISPLAY\(NULL,'([^']+)'", sql))
            self.assertEqual(set(re.findall(r"id_client=(\d+)", sql)), {"51", "18404"})
        self.assertEqual(text("sql/11_equivalence.sql").count(" MINUS "), 4)

    def test_reporting(self):
        grants = [s for s in text("admin/droits_orcl19.sql").upper().splitlines()
                  if s.startswith("GRANT ") and s.endswith(" TO ROLE_REPORTING;")]
        self.assertEqual(len(grants), 5)
        for grant in grants:
            self.assertTrue(grant.startswith("GRANT SELECT ON APP_OWNER1.V_REPORT_"), grant)
        self.assertNotIn("RECHERCHER_CLIENTS_VULN", text("admin/droits_orcl19.sql").upper())

    def test_report(self):
        pdf = (ROOT / "rapport/Rapport_ORCL19.pdf").read_bytes()
        self.assertEqual(len(re.findall(rb"/Type\s*/Page\b", pdf)), 7)
        self.assertTrue(pdf.rstrip().endswith(b"%%EOF"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
