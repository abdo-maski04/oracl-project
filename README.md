# Projet universitaire Oracle Database 19c

Ce projet étudie l’administration, la sécurité, l’optimisation SQL et la sauvegarde logique d’une base de commerce électronique. L’objectif pédagogique est de justifier les choix techniques par des contrôles reproductibles et des preuves, en distinguant les expériences réalisées des travaux encore à confirmer.

La base du laboratoire est **ORCL**, avec le schéma principal **APP_OWNER1** et **825 030 lignes**. Le compte historique `APP_OWNER` est distinct et doit rester intact.

## Environnement

| Composant | Configuration du laboratoire |
|---|---|
| Système | Windows 10, PowerShell |
| SGBD | Oracle Database 19c, ORCL non-CDB |
| Connexion | Service `orcl`, port `1521` |
| Clients | SQL*Plus 19c, Data Pump (`expdp`, `impdp`) |
| Automatisation | Python 3.10 ou supérieur ; tests locaux sans Oracle |
| Lanceur | `Oracle.cmd`, depuis la racine du dépôt |

## Modèle de données

| Table | Rôle | Lignes |
|---|---|---:|
| CLIENTS | Clients et coordonnées fictives | 20 000 |
| CATEGORIES | Classification des produits | 30 |
| PRODUITS | Catalogue et prix courants | 5 000 |
| COMMANDES | Client, date et statut | 200 000 |
| LIGNES_COMMANDE | Produits, quantités et prix historiques des ventes | 600 000 |
| **Total** | | **825 030** |

Un client possède plusieurs commandes ; chaque commande contient des lignes liées aux produits, eux-mêmes rattachés aux catégories. Les clés et contraintes sont définies dans [sql/01_schema.sql](sql/01_schema.sql). Voir la [capture du chargement initial](preuves/01_installation/chargement_reussi.PNG).

## Organisation du dépôt

| Chemin | Contenu principal |
|---|---|
| `Oracle.cmd`, `Oracle.ps1` | Lancement d’une phase ou lecture du bilan |
| `sql/` | Modèle, génération, requêtes, index composite, réécriture et équivalence |
| `admin/` | Prérequis, rôles, privilèges, audit et contrôles administratifs |
| `mesures/` | Plans, chronométrages, lectures logiques et analyse des CSV |
| `backup/` | Paramètres Data Pump et contrôles de restauration |
| `tests/` | Pilote des campagnes, tests locaux et tests SQL |
| `preuves/` | CSV, captures et synthèses ; sessions brutes conservées localement |
| `rapport_projet.pdf` | Rapport final du projet |
| `rapport/` | Archives : anciens rapports, source Markdown et modèle à compléter |
| `docs/` | Guides, coordination du binôme, contrôles et publication GitHub |
| `outils/` | Outil de publication Git ; à exécuter uniquement sur décision explicite |

Commencer par le [guide des campagnes](docs/00_COMMENCEZ_ICI.md). Le [détail du nettoyage de la racine](docs/NETTOYAGE_RACINE.md) répertorie les déplacements et les chemins conservés.

## Installation et exécution

Installer Oracle 19c, les clients SQL*Plus/Data Pump et Python, puis vérifier le `PATH` :

```powershell
python --version
sqlplus -V
```

Ouvrir PowerShell à la racine du dépôt, branche `main`. Aucun paquet Python supplémentaire n’est nécessaire aux tests locaux ci-dessous.

Sur le laboratoire existant, **ne pas réinstaller, recréer les comptes ou recharger les données**. `sql/01_INSTALLER_APPLICATION.sql` et certains scripts historiques sont volontairement bloqués. Pour un laboratoire neuf, faire revoir le provisionnement, les tablespaces, quotas et droits à partir du [guide ORCL19](admin/ORCL19.md) avant toute exécution : le dépôt n’est pas un installateur automatique.

```powershell
.\Oracle.cmd bilan
.\Oracle.cmd installation
```

`bilan` ne se connecte pas à Oracle. `installation` contrôle l’état existant en lecture seule ; cette phase n’installe rien. Utiliser la saisie interactive habituelle de SQL*Plus, sans stocker de secret. Les collectes administratives utilisent l’authentification Windows locale déjà autorisée ; le lanceur n’accorde aucun droit DBA.

Le serveur par défaut est `127.0.0.1`. Pour un autre serveur du laboratoire, configurer uniquement le nom DNS ou l’IPv4 dans la console actuelle :

```powershell
$env:ORACLE_HOST = 'pc-labo.example.test'
```

### Campagnes disponibles

Une invocation exécute une seule phase. Ne pas lancer toutes les phases en boucle.

| Phase | Compte | Portée et précautions |
|---|---|---|
| `bilan` | Aucune connexion | Derniers résultats locaux et empreintes des journaux |
| `reseau`, `installation` | APP_OWNER1 | Session et état de la base ; `reseau` ne prouve pas une connexion distante |
| `administration` | SYS local | Collecte des paramètres, profils, quotas et rôles |
| `reporting`, `operateur` | Compte applicatif correspondant | Accès autorisés/refusés ; certains tests comportent du DML de laboratoire |
| `liaison` | APP_OWNER1 | Recherche avec paramètres liés |
| `audit` | SYS local | Configuration attendue des politiques, audit INSERT OFF |
| `reprise` | SYS local | Collecte des prérequis Data Pump uniquement |
| `avant`, `apres` | APP_OWNER1 | Plans et mesures ; insertions de test bloquées par défaut, validation explicite requise |
| `reecriture` | APP_OWNER1 | Équivalence et mesures R1, après les phases requises |
| `revalider` | Aucune connexion | Analyse des journaux avant/après déjà présents localement |

Exemples de contrôles séparés, après vérification des comptes et des prérequis :

```powershell
.\Oracle.cmd administration
.\Oracle.cmd audit
.\Oracle.cmd reprise
```

Les sorties détaillées sont conservées dans `preuves/<partie>/sessions/<campagne>/`, ignoré par Git. Un clone GitHub ne contient pas ces sessions privées : les CSV publiés sont consultables, mais la revalidation locale exige les journaux originaux. Le [guide technique](docs/FINALISATION_TECHNIQUE.md) décrit les contrôles restants et les protections des mesures DML.

## Administration, rôles et sécurité

- `APP_OWNER1` porte les objets applicatifs. Les tablespaces du projet et de restauration sont séparés.
- `APP_REPORTING` utilise `ROLE_REPORTING`, avec lecture des vues de reporting, dont une vue de clients anonymisés.
- `APP_OPERATEUR` utilise `ROLE_OPERATEUR`, avec les opérations métier prévues et une mise à jour limitée au statut des commandes.
- Les tests vérifient les autorisations et les refus ; ils ne justifient pas l’attribution automatique de privilèges.
- La recherche utilise des paramètres liés. La variante vulnérable historique ne doit pas être déployée aux utilisateurs.
- Les politiques portent sur les suppressions, modifications de produits et insertions de lignes. `ORA_LOGON_FAILURES` reste inchangée. Un contrôle de configuration réussi ne prouve ni les événements témoins ni le coût d’audit.

Voir les [politiques observées](preuves/04_securite/01_politiques_audit.PNG), les [rôles observés](preuves/04_securite/03_roles_oracle.PNG) et le [guide d’administration](admin/ORCL19.md). Les scripts de droits et de bascule d’audit ne sont pas à rejouer sur la base installée.

## Optimisation SQL

L’index composite `IX_COMMANDES_CLIENT_DATE_ID` ordonne `COMMANDES` par `(ID_CLIENT, DATE_COMMANDE DESC, ID_COMMANDE DESC)`. La réécriture de R1 limite d’abord les commandes retenues avant l’agrégation de leurs lignes ; son équivalence est contrôlée séparément.

Les valeurs suivantes proviennent du [CSV de revalidation des temps](preuves/03_optimisation/revalidation_20261228_133721_478305_temps.csv), sur cinq répétitions par scénario :

| Scénario | Médiane avant (ms) | Médiane après index (ms) | Gain médian publié |
|---|---:|---:|---:|
| R1 gros client | 226 | 20 | 91,15 % |
| R1 client typique | 247 | 1 | Non calculé : sous résolution |
| R2 un mois | 331 | 169 | 48,94 % |
| R2 douze mois | 774 | 294 | 62,02 % |
| R3 trois mois | 366 | 165 | 54,92 % |

Les résultats après réécriture figurent dans le [CSV de réécriture](preuves/03_optimisation/reecriture_20261228_134256_112628_temps.csv). Les deux médianes R1 y valent 1 ms, avec des passages à zéro : **ces mesures sont sous la résolution du chronomètre et ne permettent pas d’annoncer un gain précis**. Zéro ne signifie pas un traitement instantané.

Les évolutions observées dépendent aussi des caches, de la charge et de l’environnement ; elles ne sont pas toutes attribuables au seul index. Les [plans comparés](preuves/03_optimisation/revalidation_20261228_133721_478305_plans.csv) sont estimés, pas des statistiques d’exécution réelles. Les valeurs historiques du coût d’insertion restent provisoires : les mesures définitives du coût de l’index et de l’audit sont à confirmer.

## Sauvegarde et restauration logique T0

Les paramètres [export](backup/export_t0.par) et [import](backup/import_t0_restauration.par) utilisent `DP_ECOM`, avec remappage de `APP_OWNER1` vers `APP_RESTORE` et de `TS_PROJET_ORACLE` vers `TS_REPRISE`.

| Contrôle réalisé | Résultat | Preuve |
|---|---|---|
| Export Data Pump T0 | Réussi en **60 s** | [Fin d’export](preuves/05_reprise/05_export_t0_reussi.PNG) |
| Import Data Pump | Réussi en **25 s** | [Fin d’import](preuves/05_reprise/01_import_t0_reussi.PNG) |
| Volume restauré | **825 030 lignes** sur cinq tables | [Relevé APP_RESTORE](preuves/05_reprise/02_comptage_restauration.PNG) |
| Intégrité contrôlée | **0 contrainte non valide ; 0 ligne orpheline** | [Contrôles](preuves/05_reprise/03_integrite_restauration.PNG) |
| Tables restaurées | Dans **TS_REPRISE** | [Tablespaces](preuves/05_reprise/04_tablespace_restauration.PNG) |

Le relevé affiché utilise les statistiques `DBA_TABLES.NUM_ROWS` ; une vérification exacte par `COUNT(*)` et comparaison des deux schémas est préparée dans [backup/06_preuves_t0.sql](backup/06_preuves_t0.sql). Ces preuves sont des captures existantes, pas une nouvelle exécution.

**L’import de 25 secondes n’est pas un RTO complet.** Le scénario d’incident T1, le retour du service et le RTO/RPO complet ne sont pas validés. Aucun nouvel import, incident, DELETE, DROP ou TRUNCATE n’est nécessaire pour consulter le projet. Le [runbook historique](backup/RUNBOOK_RECUPERATION.md) décrit un exercice distinct soumis à autorisation.

## Résultats vérifiés et limitations

| Statut | Signification |
|---|---|
| PASS | Les contrôles précis de la phase ont réussi ; pas une validation globale du projet |
| COLLECTE UNIQUEMENT | Des informations ont été relevées ; la capacité opérationnelle n’a pas été testée par cette phase |
| NON TESTÉ | La mesure ou la validation correspondante manque |

`administration` et `reprise` sont des collectes. `audit` PASS valide la configuration attendue, avec INSERT OFF. Les lectures logiques, coûts définitifs index/audit, événements témoins complets et scénario T1 restent à confirmer. Des captures historiques affichent encore PASS pour une collecte : consulter le [bilan technique CSV](preuves/bilan_technique_20261228.csv) et sa portée plutôt que le seul nom d’une capture.

Le **[rapport final du projet](rapport_projet.pdf)** est disponible à la racine du dépôt.

Le dossier [rapport/](rapport/) conserve les archives : [ancien rapport ORCL19](rapport/Rapport_ORCL19.pdf), [source Markdown historique](rapport/Rapport_ORCL19.md) et [ancien modèle à compléter](rapport/Rapport_Projet_Oracle_a_completer.pdf). Ces documents antérieurs sont conservés pour la traçabilité ; ils ne constituent pas le rapport final et peuvent présenter des états de validation anciens.

## Vérifications locales sans Oracle

```powershell
python -m unittest discover -s tests -p "test_*.py"
python -m unittest discover -s mesures -p "test_*.py"
git diff --check
```

Ces tests utilisent les fichiers du dépôt et des données temporaires ; ils ne valident pas une nouvelle installation Oracle.

## Publication GitHub

Les dumps, secrets, environnements locaux et sessions brutes restent exclus. Les captures et CSV utiles sont préservés ; leur extension seule ne suffit pas à autoriser leur publication. Consulter la [revue des preuves et les commandes Git](docs/PUBLICATION_GITHUB.md) et la [liste explicite des fichiers retenus](docs/publication-fichiers.txt). Aucun commit ou push n’est exécuté automatiquement.
