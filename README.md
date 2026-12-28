# Administration et optimisation Oracle 19c

[Dépôt officiel](https://github.com/abdo-maski04/oracle-project) · branche unique main

Depuis la racine sur PC1, lancer .\Oracle.cmd bilan puis .\Oracle.cmd installation. Le [guide des phases](00_COMMENCEZ_ICI.md) distingue les collectes DBA, les essais applicatifs et les étapes manuelles. La campagne en cours n'a pas encore produit de nouvelles sorties Oracle. La référence historique reste utilisable indépendamment de cette campagne.

Pour publier les commits locaux sous Windows, utiliser python -X utf8 publier.py. Le script contrôle les URL, examine les références de GitHub et lance les tests hors ligne avant git push origin main. Il ne fait aucun git add global. Une fusion automatique n'est admise que pour un arbre inchangé ou des ajouts documentaires sans collision. En cas de conflit ou de dépôt non vide sans main, il s'arrête sans publication. La confirmation exige le même hash sur les deux machines.

ORCL non-CDB, service orcl, propriétaire actif APP_OWNER1. APP_OWNER existe séparément. Ne pas rejouer les installateurs, les créations ni le chargement. Les 825 030 lignes et les 25 chronométrages sont documentés dans preuves/. La connexion directe depuis la session de développement est bloquée. Les étapes restantes sont à valider sur PC1.

Commencer par [les contrôles de reprise](admin/ORCL19.md), puis [les expériences](mesures/ORDRE_EXPERIENCES.md). Consulter [le suivi](00_COMMENCEZ_ICI.md). Toute opération de droits, audit, incident ou restauration exige une autorisation distincte. Préserver les données fictives et exclure les secrets et journaux bruts de Git.

[Rapport technique de sept pages](rapport/Rapport_ORCL19.pdf) · [Synthèse des mesures](preuves/03_optimisation/synthese_avant.csv) · [Soutenance](preuves/06_soutenance/soutenance.md) · [Sécurité](preuves/04_securite/securite.md) · [Reprise](backup/RUNBOOK_RECUPERATION.md)

## Serveur Oracle sous Windows

Les lanceurs Oracle.cmd et Oracle.ps1 lisent la variable d’environnement ORACLE_HOST pour APP_OWNER1, APP_REPORTING et APP_OPERATEUR. Par défaut, une valeur absente ou vide utilise 127.0.0.1. Le port reste 1521 et le service reste orcl. Les collectes SYSDBA utilisent toujours l’authentification Windows locale sur PC1.

Depuis PowerShell, remplacer le nom d’exemple par le nom DNS ou l’adresse IPv4 du serveur, sans préfixe, port, service ni identifiants. La première ligne configure la console actuelle. La seconde mémorise le réglage pour les nouvelles consoles Windows de cet utilisateur.

~~~powershell
$env:ORACLE_HOST = 'pc-labo.example.test'
[Environment]::SetEnvironmentVariable('ORACLE_HOST', $env:ORACLE_HOST, 'User')
~~~

Pour revenir au serveur local, effacer la variable de la console et du profil utilisateur.

~~~powershell
Remove-Item Env:ORACLE_HOST -ErrorAction SilentlyContinue
[Environment]::SetEnvironmentVariable('ORACLE_HOST', $null, 'User')
~~~

Le mot de passe se saisit uniquement dans l’invite masquée de SQL*Plus. Ne pas le stocker dans ORACLE_HOST, dans les fichiers de configuration ou dans Git. La commande suivante teste la construction des connexions sans démarrer Oracle.

~~~powershell
python tests/test_campagne.py OracleConnection -v
~~~

## Audit Oracle 19c

Consulter [l’installation et la vérification de l’audit](admin/ORCL19.md#audit-unifié). La politique Oracle ORA_LOGON_FAILURES reste inchangée. Le lanceur .\\Oracle.cmd audit vérifie les définitions, les activations et l’état initial OFF des insertions sans modifier Oracle. Pendant la mesure ON, ce contrôle de l’état initial doit échouer.

## Structure

| Chemin | Contenu |
|---|---|
| `01_INSTALLER_APPLICATION.sql` | Archive bloquée pour éviter toute réinstallation sur ORCL. |
| `02_INSTALLER_FONCTIONS.sql` | Migration facultative des vues et de la recherche liée après revue. Aucun déploiement de la variante vulnérable. |
| `sql/` | Tables, contraintes, génération déterministe, requêtes, vérifications, index/requête réécrite, équivalence. |
| `admin/` | Provisionnement initial désactivé, rôles/grants, profil, audit unifié, tests de coûts, vérification PUBLIC, schema-only. |
| `backup/` | Parfiles Data Pump, incident T0/T1, import en schéma de secours et réconciliation contrôlée. |
| `mesures/` | Plans R1/R2/R3, 5 répétitions, index composite, réécriture et coût sur 10 000 INSERT. |
| `tests/` | Tests des contraintes, des rôles avec erreurs attendues et requêtes de reporting via vues. |
| `rapport/` | Rapport ORCL19, source et modèle Word initial conservé. |

## Résultats à capturer (NE PAS INVENTER)

1. Oracle : version, mode non-CDB, RAM/SYSTEM, `USER_SEGMENTS`, privilèges/quota disponibles.
2. Données : cinq `COUNT(*)`, 5 % de commandes annulées, top 20 % des produits en quantité, effet saisonnier, clients très actifs.
3. Administration : deux comptes, matrice de privilèges, opération accordée/refusée + code ORA pour chacun.
4. Reprise : export Data Pump log, T0/T1, nombre de lignes supprimées, import log, restauration, RTO, RPO, contraintes VALIDATED et comptages.
5. Optimisation : R1 gros client et client typique (12 mois), R2 1/12 mois, R3 3 mois. Cinq mesures, médianes, résultats identiques avant/après, plans et si possible Buffers/A-Rows, taille index, 10 000 insertions avec/sans index.
6. Sécurité : profil, ORA-28000, état de PUBLIC, audit et acteur/heure/poste/SQL, coût audit, exclusion des PII, injection démontrée puis corrigée.

## Limites de licence/droits

- `FLASHBACK`, `RMAN`, FGA, audit unifié et `V$SQL_PLAN_STATISTICS_ALL` dépendent de votre édition, configuration, autorisations et rétention. Ne jamais prétendre avoir effectué une expérience non réalisée. `DBMS_XPLAN.DISPLAY` après EXPLAIN PLAN ne contient **que les estimations**.
- `APP_OWNER1 NO AUTHENTICATION` empêche sa connexion; toujours le programmer en dernier et conserver une stratégie DBA pour rejouer le projet.
- La procédure d'injection vulnérable n'est **jamais accordée** aux utilisateurs finaux : elle sert seulement à une démo éducative de laboratoire.
- Les comptes et les mots de passe ne sont pas sauvegardés dans ce dépôt; les scripts DBA vous les demandent interactuellement.

## Documentation officielle (Oracle 19c)

- [CREATE AUDIT POLICY](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/CREATE-AUDIT-POLICY-Unified-Auditing.html)
- [CREATE PROFILE](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/CREATE-PROFILE.html)
- [Schema-only accounts](https://docs.oracle.com/en/database/oracle/oracle-database/19/dbseg/schema-only-accounts.html)
