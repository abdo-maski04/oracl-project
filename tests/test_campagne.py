"""Tests unitaires isolés. Aucune connexion Oracle ni preuve de campagne."""
import os
import re
import sqlite3
import json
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


class AuditPolicies(unittest.TestCase):
    """Exécuter les prédicats du dictionnaire dans SQLite, sans session Oracle."""

    def setUp(self):
        self.install = (c.ROOT / "admin/02_audit_unifie.sql").read_text(encoding="utf8")
        self.verify = (c.ROOT / "admin/03_audit_verifier.sql").read_text(encoding="utf8")
        self.db = sqlite3.connect(":memory:")
        self.addCleanup(self.db.close)
        self.db.executescript("""
            CREATE TABLE audit_unified_policies(policy_name, audit_option, object_schema,
                object_name, object_type DEFAULT 'TABLE', condition_eval_opt DEFAULT 'NONE',
                audit_only_toplevel DEFAULT 'NO');
            CREATE TABLE audit_unified_enabled_policies(policy_name, success, failure DEFAULT 'YES',
                entity_name DEFAULT 'ALL USERS', entity_type DEFAULT 'USER', enabled_option DEFAULT 'BY USER');
            INSERT INTO audit_unified_policies(policy_name,audit_option)
                VALUES ('ORA_LOGON_FAILURES','LOGON');
            INSERT INTO audit_unified_enabled_policies(policy_name,success)
                VALUES ('ORA_LOGON_FAILURES','NO');
        """)

    def installed(self):
        self.db.executescript("""
            INSERT INTO audit_unified_policies(policy_name,audit_option,object_schema,object_name) VALUES
            ('POL_SUPPRESSIONS_ECOM','DELETE','APP_OWNER1','COMMANDES'),
            ('POL_SUPPRESSIONS_ECOM','DELETE','APP_OWNER1','LIGNES_COMMANDE'),
            ('POL_PRODUITS_UPDATE','UPDATE','APP_OWNER1','PRODUITS'),
            ('POL_INSERT_LIGNES_ECOM','INSERT','APP_OWNER1','LIGNES_COMMANDE');
            INSERT INTO audit_unified_enabled_policies(policy_name,success) VALUES
            ('POL_SUPPRESSIONS_ECOM','YES'),('POL_PRODUITS_UPDATE','YES');
        """)

    def violations(self, script):
        errors = []
        for query, expected, code in re.findall(
                r"(select [^;]*? into n\s+from [^;]+);\s*if n<>(\d+) then raise_application_error\((-\d+),",
                script, re.I):
            if "audit_unified_" in query:
                value = self.db.execute(query.replace(" into n", "")).fetchone()[0]
                if value != int(expected):
                    errors.append(code)
        return errors

    def test_installation(self):
        self.assertEqual(self.violations(self.install), [])
        ddl = re.findall(r"execute immediate '([^']+)'", self.install)
        self.assertEqual([cmd.split()[3] for cmd in ddl[:3]],
                         ["POL_SUPPRESSIONS_ECOM", "POL_PRODUITS_UPDATE", "POL_INSERT_LIGNES_ECOM"])
        self.assertEqual(ddl[3:], ["AUDIT POLICY POL_SUPPRESSIONS_ECOM", "AUDIT POLICY POL_PRODUITS_UPDATE"])
        self.assertNotRegex(self.install, r"(?i)\b(noaudit|drop|purge|truncate)\b")
        self.assertLess(self.install.index("-20206"), self.install.index("execute immediate"))
        self.db.execute("UPDATE audit_unified_enabled_policies SET success='YES'")
        self.assertIn("-20206", self.violations(self.install))
        self.installed()
        self.assertIn("-20204", self.violations(self.install))

    def test_policy_states(self):
        self.assertIn("-20212", self.violations(self.verify))
        self.installed()
        self.assertEqual(self.violations(self.verify), [])
        for statement, code in [
            ("DELETE FROM audit_unified_policies WHERE audit_option='LOGON'", "-20211"),
            ("DELETE FROM audit_unified_policies WHERE audit_option='INSERT'", "-20212"),
            ("UPDATE audit_unified_policies SET object_schema='OTHER' WHERE audit_option='DELETE'", "-20212"),
            ("UPDATE audit_unified_policies SET object_name='COMMANDES' WHERE audit_option='DELETE'", "-20212"),
            ("UPDATE audit_unified_policies SET audit_option='SELECT' WHERE audit_option='UPDATE'", "-20212"),
            ("UPDATE audit_unified_policies SET condition_eval_opt='SESSION' WHERE audit_option='INSERT'", "-20212"),
            ("INSERT INTO audit_unified_policies(policy_name) VALUES ('POL_ECHECS_CONNEXION')", "-20213"),
            ("INSERT INTO audit_unified_enabled_policies(policy_name,success) VALUES ('POL_INSERT_LIGNES_ECOM','YES')", "-20214"),
            ("DELETE FROM audit_unified_enabled_policies WHERE policy_name='POL_SUPPRESSIONS_ECOM'", "-20214"),
            ("UPDATE audit_unified_enabled_policies SET entity_name='APP_OWNER1'", "-20215"),
            ("UPDATE audit_unified_enabled_policies SET success='YES' WHERE policy_name='ORA_LOGON_FAILURES'", "-20215"),
            ("UPDATE audit_unified_enabled_policies SET failure='NO'", "-20215"),
            ("UPDATE audit_unified_enabled_policies SET success='NO' WHERE policy_name='POL_PRODUITS_UPDATE'", "-20215"),
        ]:
            with self.subTest(statement=statement):
                self.db.execute("SAVEPOINT scenario")
                self.db.execute(statement)
                self.assertIn(code, self.violations(self.verify))
                self.db.execute("ROLLBACK TO scenario")

    def test_collection_alone_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            logs = root / "sessions/unit"
            logs.mkdir(parents=True)
            log = logs / "audit_unit.lst"
            base = "SESSION_OK;audit;SYS;test\nFIN_PHASE_audit\n"
            markers = ["AUDIT_POLICIES_OK", "FIN_VERIFICATION_AUDIT"]
            for extra in ("", *markers):
                log.write_text(base + extra)
                with self.assertRaises(ValueError):
                    c.validate("audit", log)
            log.with_suffix(".json").write_text(json.dumps({"etat":"PASS", "sha256":c.digest(log)}))
            with patch.object(c, "home", return_value=root):
                self.assertEqual(c.history("unit")["audit"]["etat"], "NON TESTÉ")
            log.write_text(base + "\n".join(markers))
            c.validate("audit", log)


class Campaign(unittest.TestCase):
    def test_legacy_collection_status_and_integrity(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            logs = root / "sessions/unit"
            logs.mkdir(parents=True)
            raw = logs / "reprise_unit.lst"
            raw.write_text("collection")
            raw.with_suffix(".json").write_text(json.dumps({
                "etat": "PASS", "sha256": c.digest(raw), "detail": "Collecte uniquement"}))
            with patch.object(c, "home", return_value=root):
                self.assertEqual(c.history("unit")["reprise"]["etat"], "COLLECTE UNIQUEMENT")
                raw.with_suffix(".json").write_text(json.dumps({
                    "etat": "COLLECTE UNIQUEMENT", "sha256": c.digest(raw), "detail": "Collecte uniquement"}))
                raw.write_text("altered")
                self.assertEqual(c.history("unit")["reprise"]["etat"], "FAIL")

    def test_csv_summary_does_not_overwrite(self):
        import csv
        with tempfile.TemporaryDirectory() as folder, patch.object(c, "history", return_value={}):
            out = Path(folder) / "bilan.csv"
            c.summary("unit", out)
            with out.open(encoding="utf8", newline="") as src:
                rows = list(csv.DictReader(src, delimiter=";"))
            self.assertEqual(len(rows), len(c.PHASES))
            self.assertTrue(all(row["etat"] == "NON TEST?" for row in rows))
            with self.assertRaises(FileExistsError):
                c.summary("unit", out)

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
