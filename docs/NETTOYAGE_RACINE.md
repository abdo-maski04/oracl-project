# Nettoyage de la racine

Les dix déplacements suivants ont été réalisés avec `git mv` sur `main`, sans suppression de fichier technique, sans commande Oracle et sans commit ni push.

| Ancien chemin | Nouveau chemin |
|---|---|
| `00_COMMENCEZ_ICI.md` | `docs/00_COMMENCEZ_ICI.md` |
| `00_PARTAGE_RESEAU_2_PC.md` | `docs/00_PARTAGE_RESEAU_2_PC.md` |
| `00_SUIVI_BINOME.csv` | `docs/00_SUIVI_BINOME.csv` |
| `CONTROLES_AVANT_REMIS.md` | `docs/CONTROLES_AVANT_REMIS.md` |
| `FINALISATION_TECHNIQUE.md` | `docs/FINALISATION_TECHNIQUE.md` |
| `REPARTITION_BINOME.md` | `docs/REPARTITION_BINOME.md` |
| `00_TEST_CONNEXION.sql` | `sql/00_TEST_CONNEXION.sql` |
| `01_INSTALLER_APPLICATION.sql` | `sql/01_INSTALLER_APPLICATION.sql` |
| `02_INSTALLER_FONCTIONS.sql` | `sql/02_INSTALLER_FONCTIONS.sql` |
| `publier.py` | `outils/publier.py` |

Les commandes documentées continuent à partir de la racine du dépôt. Les inclusions SQL*Plus des deux scripts déplacés utilisent maintenant leur dossier `sql/`. Le blocage de l’installateur historique est conservé. Les messages des scripts de mesure pointent vers `docs/FINALISATION_TECHNIQUE.md`. L’outil de publication retrouve la racine via son dossier parent ; il n’a pas été exécuté.

`README.md`, `Oracle.cmd`, `Oracle.ps1` et `rapport_projet.pdf` restent à la racine. Les rapports, preuves, données et fichiers techniques sont conservés. Les fichiers locaux ignorés `PC1_SERVEUR.md`, `PC2_CLIENT.md` et les caches Python ne sont pas déplacés ni ajoutés à Git.

## Revue avant le futur commit

`git mv` prépare les renommages dans l’index. Les adaptations de chemins doivent également être ajoutées avant le futur commit ; aucun commit ne doit être créé avant validation du binôme. La liste explicite [publication-fichiers.txt](publication-fichiers.txt) inclut les nouveaux chemins.

```powershell
git diff HEAD --stat
git diff HEAD --summary
git diff HEAD
```

Les captures et CSV non suivis qui étaient hors sélection avant le nettoyage restent hors sélection. Ne pas utiliser d’ajout global.

## Contrôles sans Oracle

```powershell
python -m unittest discover -s tests -p "test_*.py"
python -m unittest discover -s mesures -p "test_*.py"
git diff --check
git diff --cached --check
```

Les tests vérifient notamment les inclusions SQL et le maintien du blocage des scripts sensibles. Ils ne constituent pas une exécution SQL*Plus réelle.
