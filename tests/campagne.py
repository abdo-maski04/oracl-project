"""Une seule phase par invocation. Connexion interactive native SQL*Plus."""
import argparse
import csv
import hashlib
from ipaddress import IPv4Address
import json
import os
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "mesures"))
from analyser import BASE, extract, resolution_notes
from cout import timings
from comparer import readings, compare

OWNER = "APP_OWNER1"
DBA = "SYS"
ERROR = re.compile(r"\b(?:ORA|PLS|SP2|TNS|LRM)-\d{3,6}\b")
# dossier, compte, prérequis, scripts (liste fermée)
PHASES = {
    "reseau": ("00_reseau", OWNER, (), ["tests/reseau.sql"]),
    "installation": ("01_installation", OWNER, (), ["tests/etat_installation.sql"]),
    "administration": ("02_administration", DBA, (), ["admin/verifier_orcl19.sql"]),
    "reporting": ("04_securite", "APP_REPORTING", (), ["tests/test_role_reporting.sql", "tests/confidentialite.sql",
                                                         "tests/test_reporting_r1_r2_r3.sql"]),
    "operateur": ("04_securite", "APP_OPERATEUR", (), ["tests/test_role_operateur.sql"]),
    "liaison": ("04_securite", OWNER, ("installation",), ["sql/07_test_injection.sql"]),
    "audit": ("04_securite", DBA, (), ["admin/03_audit_verifier.sql"]),
    "reprise": ("05_reprise", DBA, (), ["backup/00_directory_admin.sql"]),
    "avant": ("03_optimisation", OWNER, ("installation",), ["mesures/01_plans_reference.sql",
                                                           "mesures/06_cout_index_insertion.sql", "mesures/07_lectures.sql"]),
    "apres": ("03_optimisation", OWNER, ("avant",), ["mesures/03_plans_apres_index.sql",
                                                       "mesures/02_mesurer_5fois.sql",
                                                       "mesures/06_cout_index_insertion.sql", "mesures/07_lectures.sql"]),
    "reecriture": ("03_optimisation", OWNER, ("avant","apres"), ["sql/11_equivalence.sql",
                                                          "mesures/04_plan_r1_recrit.sql",
                                                          "mesures/05_mesurer_r1_recrit.sql"]),
}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def expand(path):
    """Conserver le SQL original et centraliser la fermeture de session et le spool."""
    lines = []
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        cmd = line.strip().lower()
        if cmd.startswith("@@"):
            child = (path.parent / line.strip()[2:]).resolve()
            child.relative_to(ROOT)
            lines.append(expand(child))
        elif cmd and not cmd.startswith(("spool ", "exit success", "--", "set transaction read only")):
            lines.append(line)
    return "\n".join(lines)


def render(step, raw):
    folder, account, _, sources = PHASES[step]
    query = []
    for name in sources:
        body = expand(ROOT / name)
        if re.search(r"(?im)^\s*(drop|truncate|delete|grant|revoke|alter|create|commit|connect|host|start|@|!)\b", body):
            raise ValueError("Instruction non autorisee dans " + name)
        query.append("prompt SOURCE " + name + "\n" + body)
    mode = "set transaction read only;" if step in ("reseau", "installation", "liaison", "reprise", "audit", "administration") else ""
    return f"""whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off verify off feedback on serveroutput on size unlimited sqlblanklines on
set define on linesize 240 trimspool on pagesize 200
spool {raw.as_posix()} create
{mode}
begin
 if user <> '{account}' or upper(sys_context('USERENV','DB_NAME')) <> 'ORCL'
 or sys_context('USERENV','CURRENT_SCHEMA') <> user then
 raise_application_error(-20188,'Session inattendue');
 end if;
 dbms_output.put_line('SESSION_OK;{step};'||user||';'||to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS TZH:TZM'));
end;
/
""" + "\n".join(query) + f"""
prompt FIN_PHASE_{step}
spool off
exit success rollback
"""


def validate(step, path):
    text = path.read_bytes().decode("latin1")
    if ERROR.search(text):
        raise ValueError(" ".join(sorted(set(ERROR.findall(text)))))
    if f"SESSION_OK;{step};{PHASES[step][1]};" not in text or "FIN_PHASE_"+step not in text:
        raise ValueError("Session ou fin de script non confirmee")
    needed = {"audit": ["AUDIT_POLICIES_OK", "FIN_VERIFICATION_AUDIT"],
              "installation": ["FIN_VOLUMES_OK"], "administration": ["FIN_CONTROLES_ORCL19"],
              "liaison": ["PASS lignes=1", "PASS lignes=0"],
              "reporting": ["FIN_CONFIDENTIALITE", "FIN_TEST_ROLE", "Refus lecture", "Refus UPDATE"],
              "operateur": ["FIN_TEST_ROLE", "Refus lecture", "Refus UPDATE"]}
    if any(token not in text for token in needed.get(step, [])):
        raise ValueError("Resultat attendu absent")
    if step in ("avant", "apres", "reecriture"):
        count = 2 if step == "reecriture" else 5
        if len(re.findall(r"Plan hash value:\s*\d+", text, re.I)) != count:
            raise ValueError("Nombre de plans inattendu")
        if step != "reecriture":
            readings(text)
            timings(path, "NON" if step == "avant" else "OUI")
        if step == "reecriture":
            for name in ("ORIG_MOINS_REWRITE", "REWRITE_MOINS_ORIG"):
                if re.findall(r"(?m)^\s*"+name+r"\s+(\d+)", text) != ["0","0"]:
                    raise ValueError("Equivalence non prouvee")
        if step != "avant":
            extract(path.read_bytes(), step == "reecriture", extract(BASE.read_bytes()))


def home(step):
    return ROOT / "preuves" / PHASES[step][0]


def history(campaign):
    state = {}
    for key in PHASES:
        for info in sorted((home(key) / "sessions" / campaign).glob(key + "_*.json")):
            item = json.loads(info.read_text(encoding="utf8"))
            raw = info.with_suffix(".lst")
            review = raw.with_suffix(".validation")
            if key == "apres" and review.is_file():
                saved = json.loads(review.read_text(encoding="utf8"))
                if (saved.get("etat") == "PASS" and saved["sha256"] == item["sha256"]
                        and state.get("avant", {}).get("etat") == "PASS"
                        and saved["avant"] == state["avant"]["sha256"]):
                    item.update(etat="PASS", detail=saved["detail"])
            if item["etat"] in ("PASS", "COLLECTE UNIQUEMENT") and (not raw.exists() or digest(raw) != item["sha256"]):
                item.update(etat="FAIL", detail="Sortie absente ou modifiee")
            elif key == "audit" and item["etat"] == "PASS":
                try:
                    validate(key, raw)
                except ValueError:
                    item.update(etat="NON TESTÉ", detail="Ancienne collecte sans validation des politiques")
            if key in ("administration", "reprise") and item["etat"] == "PASS":
                item.update(etat="COLLECTE UNIQUEMENT", detail="Collecte terminee ; capacite operationnelle non testee")
            state[key] = item
    return state


def summary(campaign, csv_path=None):
    state = history(campaign)
    print("Campagne", campaign)
    for key in PHASES:
        item = state.get(key, {})
        print(f"{key:16} {item.get('etat', 'NON TESTÉ'):10} {item.get('detail','')}")
    if csv_path is not None:
        with Path(csv_path).open("x", encoding="utf8", newline="") as dest:
            fields = ["etape", "etat", "detail", "sortie", "sha256"]
            writer = csv.DictWriter(dest, fieldnames=fields, delimiter=";", extrasaction="ignore")
            writer.writeheader()
            for key in PHASES:
                writer.writerow(dict(state.get(key, {"etat": "NON TEST?"}), etape=key))
    return state


def revalidate(campaign):
    """Analyser les deux derniers spools locaux sans ouvrir de session Oracle."""
    state = history(campaign)
    paths = {}
    for key in ("avant", "apres"):
        if key not in state:
            raise ValueError("Sortie absente : " + key)
        entry = state[key]
        if entry["etat"] != "PASS" and not (key == "apres" and entry["detail"] == "Mesure invalide"):
            raise ValueError("Échec indépendant de la résolution : " + key)
        path = ROOT / entry["sortie"]
        if (path.parent != home(key) / "sessions" / campaign or not path.is_file()
                or digest(path) != entry["sha256"]):
            raise ValueError("Journal absent ou modifié : " + key)
        validate(key, path)
        paths[key] = path
    if state["avant"]["etat"] != "PASS":
        raise ValueError("Avant non validé")
    raw = paths["apres"]
    data = raw.read_bytes()
    notes = resolution_notes(extract(data, reference=extract(BASE.read_bytes())))
    if b"LECTURES_INDISPONIBLES" in data:
        notes.append("lectures NON TESTÉES")
    detail = "25/25 effectifs et sommes conformes. " + " | ".join(notes)
    saved = raw.with_suffix(".validation")
    if saved.is_file():
        existing = json.loads(saved.read_text(encoding="utf8"))
        if (existing.get("detail") == detail and state["apres"]["etat"] == "PASS"
                and all((home("apres") / (existing.get("prefix", "") + suffix)).is_file()
                        for suffix in (".csv", "_temps.csv", "_plans.csv", "_insertions.csv"))):
            return int(summary(campaign)["apres"]["etat"] != "PASS")
    stamp = datetime.now().astimezone()
    prefix = home("apres") / ("revalidation_" + stamp.strftime("%Y%m%d_%H%M%S_%f"))
    compare(paths, prefix)
    review = dict(sha256=state["apres"]["sha256"], avant=state["avant"]["sha256"],
                  date=stamp.isoformat(), detail=detail, etat="PASS")
    with prefix.with_suffix(".csv").open("x", encoding="utf8", newline="") as dest:
        writer = csv.DictWriter(dest, fieldnames=review.keys(), delimiter=";")
        writer.writeheader()
        writer.writerow(review)
    review["prefix"] = prefix.name
    raw.with_suffix(".validation").write_text(json.dumps(review, ensure_ascii=False, indent=2), encoding="utf8")
    return int(summary(campaign)["apres"]["etat"] != "PASS")


def oracle_connection(account):
    """Construire la cible SQL*Plus sans secret. SYSDBA reste local."""
    if account == DBA:
        return "/ as sysdba"
    host = os.environ.get("ORACLE_HOST", "").strip() or "127.0.0.1"
    try:
        IPv4Address(host)
    except ValueError:
        label = r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?"
        if (len(host) > 253 or re.fullmatch(r"[0-9.]+", host)
                or not all(re.fullmatch(label, part) for part in host.split("."))):
            raise ValueError("ORACLE_HOST doit contenir uniquement une adresse IPv4 ou un nom DNS") from None
    return f"{account}@//{host}:1521/orcl"


def run(step, campaign):
    if step == "revalider":
        return revalidate(campaign)
    if step == "bilan":
        summary(campaign)
        return 0
    folder, account, required, scripts = PHASES[step]
    connection = oracle_connection(account)
    state = history(campaign)
    for previous in required:
        if state.get(previous, {}).get('etat') == 'PASS':
            validate(previous, ROOT / state[previous]['sortie'])
        if state.get(previous, {}).get("etat") != "PASS":
            raise ValueError("Prerequis manquant : "+previous)
    if step in ("avant","apres","reecriture"):
        if state.get(step, {}).get("etat") == "PASS":
            raise ValueError("Phase deja validee. Utiliser une campagne distincte.")
        subprocess.run([sys.executable, "mesures/analyser.py"], check=True, stdout=subprocess.DEVNULL)
    now = datetime.now().astimezone()
    label = step+"_"+now.strftime("%Y%m%d_%H%M%S_%f")
    target = home(step) / "sessions" / campaign
    target.mkdir(parents=True, exist_ok=True)
    raw = target / (label+".lst")
    script = raw.with_suffix(".sql")
    with script.open("x", encoding="utf8") as output:
        output.write(render(step, raw.relative_to(ROOT)))
    env = dict(os.environ, ORACLE_SID="ORCL", NLS_LANG="AMERICAN_AMERICA.AL32UTF8")
    print("SQL*Plus", account, step, flush=True)
    if account != DBA:
        print("Mot de passe SQL*Plus (saisie masquee, puis Entree) :", flush=True)
    result = {"date": now.isoformat(), "compte": account, "etape": step, "scripts": scripts,
              "sortie": raw.relative_to(ROOT).as_posix(), "etat": "FAIL", "detail": ""}
    try:
        # stdin reste le terminal de l'utilisateur. Ne conserver que les codes d'erreur du client.
        proc = subprocess.run(["sqlplus.exe", "-L", "-S", connection, "@"+script.relative_to(ROOT).as_posix()],
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
        codes = sorted(set(ERROR.findall(proc.stdout.decode("latin1"))))
        if codes or proc.returncode:
            raise ValueError(" ".join(codes) or f"SQLPlus code {proc.returncode}")
        validate(step, raw)
        if step in ("apres","reecriture"):
            paths = {name: ROOT / state[name]['sortie'] for name in ("avant","apres") if name != step}
            paths[step] = raw
            compare(paths, home(step) / label)
        detail = "Collecte uniquement" if step in ("administration", "reprise") else "Controles verifies"
        if step == "audit":
            detail = "Politiques validees, INSERT OFF. Evenements a examiner separement"
        result.update(etat="COLLECTE UNIQUEMENT" if step in ("administration", "reprise") else "PASS", detail=detail)
        if step in ("avant","apres") and "LECTURES_INDISPONIBLES" in raw.read_bytes().decode("latin1"):
            result["detail"] = "Temps et plans verifies, lectures NON TESTÉES"
        if step in ("apres", "reecriture"):
            notes = resolution_notes(extract(raw.read_bytes(), step == "reecriture"))
            if notes:
                result["detail"] += " | " + " | ".join(notes)
    except (OSError, ValueError, ArithmeticError, subprocess.CalledProcessError) as exc:
        result["detail"] = str(exc) if not isinstance(exc,OSError) else "Client ou sortie indisponible"
    result["sha256"] = digest(raw) if raw.exists() else ""
    raw.with_suffix(".json").write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf8")
    with (home(step) / (label+".csv")).open("x", newline="", encoding="utf8") as output:
        fields = ["date","compte","etape","scripts","etat","detail","sha256"]
        writer = csv.DictWriter(output, fields, delimiter=";", extrasaction="ignore")
        writer.writeheader()
        writer.writerow(dict(result, scripts=" + ".join(scripts)))
    print(raw.relative_to(ROOT) if raw.exists() else "Pas de spool Oracle")
    summary(campaign)
    return int(result["etat"] not in ("PASS", "COLLECTE UNIQUEMENT"))


if __name__ == "__main__":
    os.chdir(ROOT)
    parser = argparse.ArgumentParser()
    parser.add_argument("etape", choices=["bilan", "revalider", *PHASES], nargs="?", default="bilan")
    parser.add_argument("--campagne", default="orcl19")
    parser.add_argument("--csv-bilan", type=Path, help="Exporter le bilan local sans ecraser un fichier existant")
    args = parser.parse_args()
    if args.csv_bilan is not None and args.etape != "bilan":
        parser.error("--csv-bilan exige bilan")
    if not re.fullmatch(r"[a-zA-Z0-9_-]{1,32}",args.campagne):
        parser.error("Identifiant de campagne invalide")
    try:
        if args.csv_bilan is not None:
            summary(args.campagne, args.csv_bilan)
            sys.exit(0)
        sys.exit(run(args.etape, args.campagne))
    except (ValueError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit("NON TESTÉ : "+str(exc))
