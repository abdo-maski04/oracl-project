> Archive de la vérification de l’ancien dépôt projet-oracle. Ces identifiants précèdent la création du nouveau dépôt oracle-project.

# Vérification après fusion du 28 décembre 2026

La fusion 8bf67de reprend exactement l’arbre de dd7c000. Le second parent d08fbe4 a le même arbre que c5eb781, déjà intégré. Aucun fichier en conflit dans l’index, aucun marqueur résiduel trouvé dans les sources et aucun fichier supprimé par rapport au second parent. git fsck --full --no-dangling et git diff --check ont réussi. Le dépôt distant n’a pas pu être relu en direct.

## Tests hors Oracle

- python tests/test_depot.py — 7 tests réussis. Chemins SQL, contrôles en lecture seule, blocages des étapes sensibles, référence CSV, paramètres des plans, droits proposés et structure du PDF.
- python mesures/test_analyser.py -v — 2 tests réussis sur les données de référence et les cas à rejeter.
- La référence Git e3474f4dc64bbd842264d91bd44372679d2ef01b reste inchangée.

Ces contrôles statiques ne valident pas la syntaxe sur Oracle. Le listener est READY via IPC. Les connexions TCP ont été refusées à la session de travail. SQL*Plus a renvoyé ORA-12546 avant exécution. Les tests de base, rôles, audit, index et récupération restent NON TESTÉS lors de cette vérification.

## Contrôle en lecture seule sur PC1

Depuis la racine dans PowerShell, laisser SQL*Plus demander le secret hors journal.

~~~powershell
sqlplus -L APP_OWNER1@//127.0.0.1:1521/orcl '@tests/etat_installation.sql'
~~~

Vérifier le code de sortie, les erreurs éventuelles et le marqueur FIN_VOLUMES_OK du nouveau fichier preuves/01_installation/etat_*.lst. Un quota différent ou une contrainte renommée demande une revue des écarts, sans modification automatique. Ne pas relancer l’installation.
