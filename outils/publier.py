"""Publier le seul main officiel. Ne crée ni branche locale ni commit de contenu."""
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OFFICIAL = "https://github.com/abdo-maski04/oracle-project.git"


def git(*args):
    # Exception limitée au dossier de travail vérifié, uniquement pour cette invocation.
    return subprocess.check_output(
        ["git", "-c", "safe.directory=" + ROOT.as_posix(), *args],
        text=True, encoding="utf8", errors="replace"
    ).strip()


def check(condition, message):
    if not condition:
        raise SystemExit("Arrêt. " + message)


def publish():
    os.chdir(ROOT)
    check(git("branch","--show-current") == "main", "Branche inattendue")
    check(git("remote","get-url","--all","origin") == OFFICIAL and
          git("remote","get-url","--push","--all","origin") == OFFICIAL, "URL non conforme")
    check(not git("status","--porcelain","--untracked-files=no"), "Modifications locales suivies à examiner")
    check(not git("ls-files","*.env","*.lst","*.log","*.dmp","*.p12","*.pem","*.key"),
          "Fichiers sensibles suivis")
    check(not any((ROOT/".git"/name).exists() for name in ("MERGE_HEAD","rebase-merge","rebase-apply","CHERRY_PICK_HEAD")),
          "Opération Git en cours")
    refs = git("ls-remote","origin")
    main = [line.split()[0] for line in refs.splitlines() if line.endswith("\trefs/heads/main")]
    check(main or not refs, "Dépôt non vide sans main. Examiner les références avant publication.")
    if main:
        git("fetch","--no-tags","origin","refs/heads/main")
        target = git("rev-parse","FETCH_HEAD")
        check(target == main[0], "Le serveur vient de changer. Relancer la vérification.")
        if target not in git("rev-list","HEAD").splitlines():
            # Ne modifier aucun fichier existant. La prévisualisation n'écrit pas dans le dossier de travail.
            preview = git("merge-tree","--write-tree","--allow-unrelated-histories","HEAD",target)
            additions = git("diff","--name-status","HEAD",preview)
            for delta in additions.splitlines():
                kind, name = delta.split("\t",1)
                check(kind == "A" and name in {"README.md","LICENSE","LICENSE.md","CODE_OF_CONDUCT.md"}
                      and not (ROOT / name).exists(), "Différence distante à examiner : " + name)
            print(git("merge","--no-edit","--allow-unrelated-histories","--no-overwrite-ignore",target))
            check(git("rev-parse","HEAD^{tree}") == preview, "Contenu fusionné inattendu")
    for suite in ("tests/test_depot.py","mesures/test_analyser.py","tests/test_campagne.py"):
        subprocess.run([sys.executable, suite], check=True)
    git("diff","--check")
    git("push","origin","main")
    head = git("rev-parse","HEAD")
    remote = git("ls-remote","origin","refs/heads/main").split()
    check(remote and remote[0] == head, "Commit distant non confirmé")
    git("fetch","--no-tags","origin","refs/heads/main:refs/remotes/origin/main")
    git("branch","--set-upstream-to=origin/main","main")
    check(git("rev-parse","origin/main") == head, "La branche distante vient de changer")
    print("PASS - main vérifiée sur GitHub", head)


if __name__ == "__main__":
    try:
        publish()
    except subprocess.CalledProcessError as exc:
        if exc.stdout:
            print(exc.stdout[:600])
        sys.exit("Publication non confirmée. Vérifier le réseau, les droits et les éventuels conflits.")
