# Migration et contrôles locaux du 28 décembre 2026

La branche principale du nouveau dépôt commence à aa8a2c8. Ce premier commit reprend les acquis. Les identifiants des anciens documents de fusion appartiennent aux archives. La sauvegarde de l'historique a passé git fsck et git bundle verify. À la réinitialisation, les 116 fichiers locaux hors Git avaient les mêmes empreintes qu'avant la migration. La référence Windows conserve sa somme SHA-256.

| Commande | Résultat hors Oracle |
|---|---|
| python tests/test_depot.py | PASS, 7 tests |
| python mesures/test_analyser.py | PASS, 2 tests |
| python tests/test_campagne.py | PASS, 7 tests |
| .\Oracle.cmd bilan | PASS, liste des phases sans contact Oracle |
| Rendu ReportLab | PASS, sept pages et tableaux de référence |

Les tests de comparaison, d'erreurs et de reprise utilisent des entrées de test en mémoire ou en répertoire temporaire. Ils ne sont pas des mesures de la base. Cinq simulations locales de publication ont contrôlé le traitement des cas dépôt vide, avance locale, conflit, absence de main sur un dépôt non vide et différence de hash après publication. Aucune simulation ne confirme la présence des commits sur GitHub.

## État expérimental
La capture des cinq volumes et les temps de référence sont antérieurs à la migration. Le texte des mesures ne précise pas la date d'exécution ni le compte. APP_OWNER1 est le schéma communiqué par l'équipe. Ne pas attribuer aux essais une date déduite du fichier.

Nouvelle campagne Oracle NON TESTÉE. Les tests TCP sont interdits dans la session de travail. Les plans, les lectures, les temps après index, la réécriture, les droits effectifs, l'audit et les indicateurs de reprise attendent des sorties Oracle. Le cahier support.pdf manque dans le dossier de projet.
