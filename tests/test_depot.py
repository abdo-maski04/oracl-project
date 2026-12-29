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
                     "backup/04_reconcilier_depuis_t0.sql", "sql/01_INSTALLER_APPLICATION.sql",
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

    def test_preconditions_comptes(self):
        # Tester les filtres SQL réels sans exécuter le PL/SQL ni les GRANT.
        block = text("admin/droits_orcl19.sql").split("\nGRANT ", 1)[0]
        checks = re.findall(
            r"select count\(\*\) into n from dba_users\s+where ([^;]+);"
            r"\s*if n<>1 then\s*raise_application_error\((-\d+),", block, re.I)
        self.assertEqual(len(checks), 2)
        db = sqlite3.connect(":memory:")
        self.addCleanup(db.close)
        db.execute("CREATE TABLE dba_users(username, account_status, authentication_type, "
                   "default_tablespace, profile)")
        accounts = [
            ("APP_REPORTING", "OPEN", "PASSWORD", "TS_PROJET_ORACLE", "PROFIL_APPLI"),
            ("APP_OPERATEUR", "LOCKED", "NONE", "TS_PROJET_ORACLE", "PROFIL_APPLI"),
        ]

        def errors(rows):
            db.execute("DELETE FROM dba_users")
            db.executemany("INSERT INTO dba_users VALUES (?,?,?,?,?)", rows)
            return [code for predicate, code in checks
                    if db.execute("SELECT COUNT(*) FROM dba_users WHERE " + predicate).fetchone()[0] != 1]

        self.assertEqual(errors(accounts), [])
        for i, code in enumerate(("-20108", "-20112")):
            other = accounts[1-i]
            self.assertEqual(errors([other]), [code])
            for field, wrong in [(1, other[1]), (2, other[2]), (3, "USERS"), (4, "DEFAULT")]:
                with self.subTest(account=accounts[i][0], field=field):
                    invalid = list(accounts[i])
                    invalid[field] = wrong
                    self.assertEqual(errors([invalid, other]), [code])

    def test_beneficiaires_roles(self):
        # Exécuter le filtre SQL réel avec des attributions fictives en mémoire.
        block = text("admin/droits_orcl19.sql").split("\nGRANT ", 1)[0]
        check = re.search(
            r"select count\(\*\) into n from dba_role_privs\s+where ([^;]+);"
            r"\s*if n>0 then\s*raise_application_error\(-20111,", block, re.I)
        self.assertIsNotNone(check)
        db = sqlite3.connect(":memory:")
        self.addCleanup(db.close)
        db.execute("CREATE TABLE dba_role_privs(grantee, granted_role, admin_option)")
        query = "SELECT COUNT(*) FROM dba_role_privs WHERE " + check.group(1)
        roles = ("ROLE_OPERATEUR", "ROLE_REPORTING")
        db.executemany("INSERT INTO dba_role_privs VALUES ('SYS', ?, 'YES')",
                       [(role,) for role in roles])
        self.assertEqual(db.execute(query).fetchone()[0], 0)
        expected = {("APP_OPERATEUR", roles[0], "NO"), ("APP_REPORTING", roles[1], "NO")}
        db.executemany("INSERT INTO dba_role_privs VALUES (?,?,?)", expected)
        db.execute("INSERT INTO dba_role_privs VALUES ('AUTRE', 'ROLE_HORS_PROJET', 'YES')")
        self.assertEqual(db.execute(query).fetchone()[0], 0)
        for role in roles:
            for account in ("SYS", "SYSTEM", "APP_OPERATEUR", "APP_REPORTING", "PUBLIC", "AUTRE_ROLE", None):
                for option in ("YES", "NO", None):
                    row = (account, role, option)
                    allowed = row in expected or (account == "SYS" and option == "YES")
                    with self.subTest(attribution=row):
                        db.execute("SAVEPOINT essai")
                        db.execute("INSERT INTO dba_role_privs VALUES (?,?,?)", row)
                        self.assertEqual(db.execute(query).fetchone()[0], 0 if allowed else 1)
                        db.execute("ROLLBACK TO essai")

    def test_grants_roles_separes(self):
        grants = re.findall(r"^GRANT ROLE_.*$", text("admin/droits_orcl19.sql"), re.M | re.I)
        self.assertCountEqual(grants, ["GRANT ROLE_OPERATEUR TO APP_OPERATEUR;",
                                       "GRANT ROLE_REPORTING TO APP_REPORTING;"])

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
