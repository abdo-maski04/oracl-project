"""Tests unitaires isolés. Aucune connexion Oracle ni preuve de campagne."""
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path
import campagne as c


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
        self.assertEqual(c.PHASES["reecriture"][2], ("apres",))


if __name__ == "__main__":
    unittest.main(verbosity=2)
