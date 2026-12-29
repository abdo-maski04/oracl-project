
<div align="center">

# Administration Oracle 19c & optimisation SQL

**Projet de fin de module — Administration Oracle et optimisation des requêtes**  
*Plateforme de commerce électronique · Année universitaire 2026–2027*

**Réalisé par : Abderrahmane Maski & Acher El Hatimi**  
**Encadré par : M. Mohamed BEN AHMED**

[**📄 Consulter le rapport final**](rapport_projet.pdf) · [**📊 Voir les résultats**](#3-résultats-des-optimisations-sql) · [**🖼️ Explorer les preuves**](#5-preuves-et-captures)

</div>

---

## Le projet en un coup d'œil

Notre objectif était de concevoir et d'administrer une base Oracle pour une plateforme de commandes en ligne, puis de **mesurer** l'effet de nos choix sur la sécurité, l'intégrité, les performances et la capacité de récupération.

Nous avons travaillé sur une base de laboratoire, avec des données synthétiques reproductibles, des scripts SQL, des campagnes de tests et des captures d'écran. Les limites de nos expériences sont précisées pour distinguer les résultats démontrés des travaux restant à confirmer.

| Oracle 19c | 825 030 enregistrements | 5 tables | 5 scénarios SQL |
|:---:|:---:|:---:|:---:|
| Instance `ORCL` | Données de commerce électronique | Modèle relationnel avec contraintes | Avant/après indexation, cinq répétitions |

| 60 s | 25 s | 0 | 0 |
|:---:|:---:|:---:|:---:|
| Export Data Pump T0 | Import Data Pump T0 | Contraintes non valides dans la copie | Lignes de commande orphelines |

> **À l'attention de notre encadrant :** pour découvrir rapidement le projet, nous conseillons de commencer par le [rapport illustré](rapport_projet.pdf), puis de consulter les tableaux de mesures et les preuves associées. Les scripts et les contrôles reproductibles sont également disponibles dans ce dépôt.

### Notre démarche

1. **Construire** un schéma relationnel cohérent et le peupler avec des données représentatives.
2. **Administrer et sécuriser** la base : comptes, rôles, privilèges et audit.
3. **Diagnostiquer** les requêtes métier à partir des plans et des temps d'exécution.
4. **Optimiser et comparer** les performances après création d'un index composite et réécriture SQL.
5. **Sauvegarder et vérifier la récupération** avec Oracle Data Pump, dans un schéma distinct de la même instance.

---

## 1. Environnement et modèle de données

| Composant | Environnement utilisé |
|---|---|
| Système | Windows 10 et PowerShell |
| Base de données | Oracle Database 19c Enterprise Edition, instance `ORCL` non-CDB |
| Clients | SQL*Plus 19c, Data Pump (`expdp` / `impdp`) |
| Automatisation | Python 3.10+ et lanceurs `Oracle.cmd` / `Oracle.ps1` |
| Schéma principal | `APP_OWNER1` |
| Schéma de vérification | `APP_RESTORE`, tablespace `TS_REPRISE` |

### Les cinq tables

| Table | Fonction métier | Enregistrements |
|---|---|---:|
| `CLIENTS` | Clients et coordonnées fictives | 20 000 |
| `CATEGORIES` | Familles de produits | 30 |
| `PRODUITS` | Catalogue et prix courants | 5 000 |
| `COMMANDES` | Commandes, dates et statuts | 200 000 |
| `LIGNES_COMMANDE` | Produits commandés, quantités et prix historiques | 600 000 |
| **TOTAL** | | **825 030** |

La structure relie les clients à leurs commandes, les commandes à leurs lignes et les produits à leurs catégories.

Des **clés primaires, clés étrangères et contraintes métier** assurent la cohérence des données.

Le schéma SQL est décrit dans [`sql/01_schema.sql`](sql/01_schema.sql).

[Voir la preuve du chargement](preuves/01_installation/chargement_reussi.PNG).

---

## 2. Administration et sécurité

Nous avons séparé les responsabilités en appliquant le **principe du moindre privilège**.

| Compte / rôle | Responsabilité |
|---|---|
| `APP_OWNER1` | Propriété des objets applicatifs |
| `APP_REPORTING` / `ROLE_REPORTING` | Consultation des vues de reporting, sans accès direct aux données personnelles non nécessaires |
| `APP_OPERATEUR` / `ROLE_OPERATEUR` | Opérations métier autorisées, dont la modification contrôlée du statut des commandes |
| `APP_RESTORE` | Cible de restauration logique, sans connexion applicative directe (`LOCKED`, authentification `NONE`) |

Les contrôles comprennent :

- Les opérations autorisées et refusées.
- La consultation des privilèges attribués.
- Les politiques d'audit unifié Oracle.
- Une recherche PL/SQL utilisant des **variables de liaison** pour éviter la concaténation des saisies dans une requête SQL.

Lors de notre vérification, trois politiques étaient activées :

- `ORA_LOGON_FAILURES`
- `POL_SUPPRESSIONS_ECOM`
- `POL_PRODUITS_UPDATE`

La politique d'audit des insertions était désactivée pour préparer une comparaison de coût.

Une politique configurée ne constitue pas, à elle seule, une preuve de tous les événements d'audit attendus.

**Preuves :** [Rôles](preuves/04_securite/03_roles_oracle.PNG) · [Comptes](preuves/04_securite/02_comptes_oracle.PNG) · [Audit](preuves/04_securite/01_politiques_audit.PNG).

---

## 3. Résultats des optimisations SQL

Trois besoins métier ont guidé nos essais :

- **R1 :** historique récent des commandes d'un client.
- **R2 :** chiffre d'affaires mensuel par catégorie.
- **R3 :** produits les plus vendus.

Pour R1, nous avons comparé un gros client et un client typique. Pour R2, deux périodes distinctes ont été testées.

### Index composite

Nous avons créé l'index :

`IX_COMMANDES_CLIENT_DATE_ID`

Sur les colonnes :

`ID_CLIENT`, `DATE_COMMANDE DESC`, `ID_COMMANDE DESC`

### Comparaison avant/après indexation

Les temps suivants sont des **médianes obtenues sur cinq passages par scénario**.

| Scénario | Avant index | Après index | Réduction médiane |
|---|---:|---:|---:|
| R1 — gros client | 226 ms | 20 ms | **91,15 %** |
| R1 — client typique | 247 ms | 1 ms | Non quantifiée avec fiabilité* |
| R2 — 1 mois | 331 ms | 169 ms | **48,94 %** |
| R2 — 12 mois | 774 ms | 294 ms | **62,02 %** |
| R3 — 3 mois | 366 ms | 165 ms | **54,92 %** |

*Certains passages ont une durée affichée de `0 ms`, inférieure à la résolution du chronomètre. Ces valeurs ne permettent pas de calculer un gain exact.*

Les effectifs et les sommes des résultats ont été contrôlés afin de ne pas confondre amélioration des performances et changement du résultat métier.

### Réécriture SQL

La réécriture de R1 consiste à sélectionner d'abord les commandes pertinentes, puis à agréger leurs lignes.

Les médianes observées après réécriture sont de 1 ms pour les deux profils R1. Toutefois, ces mesures sont sous la résolution du chronomètre : **nous ne chiffrons pas le gain supplémentaire**.

La comparaison des `PLAN_HASH_VALUE` montre également un changement de plan pour R1, mais pas pour R2 et R3. Cette information ne prouve pas, à elle seule, l'utilisation effective de l'index.

### Preuves d'optimisation

[![Comparaison des temps SQL avant et après indexation](preuves/03_optimisation/comparaison_avant_apres.PNG)](preuves/03_optimisation/comparaison_avant_apres.PNG)

*Comparaison des temps d'exécution avant et après indexation.*

**Autres preuves :** [Plans comparés](preuves/03_optimisation/comparaison_plans.PNG) · [Réécriture SQL](preuves/03_optimisation/reecriture_sql.PNG) · [CSV des mesures](preuves/03_optimisation/reecriture_20261228_134256_112628_temps.csv).

---

## 4. Sauvegarde et restauration logique

Nous avons réalisé une **sauvegarde cohérente à T0** avec Oracle Data Pump, puis importé les données dans un schéma séparé, sans remplacer les tables du schéma principal.

### Processus réalisé

```mermaid
flowchart LR
    A[APP_OWNER1] -->|Export T0| B[Dump Data Pump]
    B -->|REMAP_SCHEMA| C[APP_RESTORE]
    C --> D[TS_REPRISE]
    D --> E[Contrôles d'intégrité et de volume]
```

### Résultats

| Contrôle | Résultat | Preuve |
|---|---|---|
| Export du schéma T0 | **Réussi en 60 s** | [Capture export](preuves/05_reprise/05_export_t0_reussi.PNG) |
| Import dans `APP_RESTORE` | **Réussi en 25 s** | [Capture import](preuves/05_reprise/01_import_t0_reussi.PNG) |
| Volume dans la copie | **825 030 lignes** | [Comptages](preuves/05_reprise/02_comptage_restauration.PNG) |
| Contraintes | **0 contrainte non valide** | [Intégrité](preuves/05_reprise/03_integrite_restauration.PNG) |
| Lignes de commande | **0 ligne orpheline** | [Intégrité](preuves/05_reprise/03_integrite_restauration.PNG) |
| Tables restaurées | **5 tables dans `TS_REPRISE`** | [Tablespaces](preuves/05_reprise/04_tablespace_restauration.PNG) |

### Vérification de la restauration

[![Comptage des tables restaurées dans APP_RESTORE](preuves/05_reprise/02_comptage_restauration.PNG)](preuves/05_reprise/02_comptage_restauration.PNG)

*Vérification des cinq tables de la copie restaurée.*

Les comptages ont également été vérifiés par `COUNT(*)` dans SQL*Plus.

Le script complémentaire de vérification est [`backup/06_preuves_t0.sql`](backup/06_preuves_t0.sql).

Les fichiers binaires `.dmp` et les secrets d'accès ne sont pas publiés.

> **Limite méthodologique :** les 25 secondes représentent uniquement la durée de l'import Data Pump, et non un RTO complet. Le scénario d'incident T1, la mesure du RPO et la reprise complète sur une instance isolée ne sont pas validés. L'import a été réalisé dans la même instance Oracle, sur un autre schéma et un autre tablespace.

---

## 5. Preuves et captures

Les illustrations présentées proviennent des exécutions de notre laboratoire.

| Dossier | Contenu |
|---|---|
| [`preuves/00_reseau/`](preuves/00_reseau/) | Réseau et connexion Oracle |
| [`preuves/01_installation/`](preuves/01_installation/) | Installation et chargement |
| [`preuves/02_administration/`](preuves/02_administration/) | Environnement, droits et préconditions |
| [`preuves/03_optimisation/`](preuves/03_optimisation/) | Index, plans, mesures et réécriture |
| [`preuves/04_securite/`](preuves/04_securite/) | Comptes, rôles et audit |
| [`preuves/05_reprise/`](preuves/05_reprise/) | Sauvegarde, import et intégrité |
| [`preuves/06_soutenance/`](preuves/06_soutenance/) | Bilan des campagnes |

Le document principal reste notre :

**[📄 Rapport technique illustré — PDF](rapport_projet.pdf)**

---

## 6. Prise en main

### Organisation du dépôt

```text
Projet_Oracle/
├── README.md
├── rapport_projet.pdf
├── Oracle.cmd
├── Oracle.ps1
├── sql/
├── admin/
├── mesures/
├── backup/
├── tests/
├── preuves/
├── docs/
├── outils/
└── rapport/
```

### Consulter l'état du projet

Dans **PowerShell**, à la racine du dépôt :

```powershell
python --version
sqlplus -V
.\Oracle.cmd bilan
```

La commande `bilan` affiche les résultats déjà enregistrés, sans se connecter à Oracle.

Pour vérifier séparément l'installation existante :

```powershell
.\Oracle.cmd installation
```

Cette phase effectue des contrôles : elle n'installe pas la base de données.

Pour un serveur de laboratoire distant, configurer le nom du serveur ou son adresse IP dans la session courante :

```powershell
$env:ORACLE_HOST = 'nom-ou-ip-du-serveur'
```

Cette adresse est un exemple à adapter. Aucun mot de passe ne doit être enregistré dans le dépôt.

Sur un laboratoire existant, il ne faut ni recréer les comptes ni recharger les données sans vérification préalable.

Voir le [guide de démarrage](docs/00_COMMENCEZ_ICI.md) et le [guide Oracle 19c](admin/ORCL19.md).

### Campagnes principales

| Commande | Portée |
|---|---|
| `.\Oracle.cmd bilan` | Synthèse locale, sans connexion Oracle |
| `.\Oracle.cmd reseau` | Contrôles de session et d'environnement |
| `.\Oracle.cmd installation` | Contrôle de l'installation existante |
| `.\Oracle.cmd administration` | Collecte des paramètres et privilèges |
| `.\Oracle.cmd reporting` / `operateur` | Vérification des droits des comptes |
| `.\Oracle.cmd audit` | Contrôle des politiques configurées |
| `.\Oracle.cmd reprise` | Collecte des prérequis de restauration |
| `.\Oracle.cmd avant` / `apres` / `reecriture` | Mesures SQL et contrôles d'équivalence |

Ces commandes doivent être utilisées séparément, en respectant les prérequis.

### Tests locaux sans Oracle

```powershell
python -m unittest discover -s tests -p "test_*.py"
python -m unittest discover -s mesures -p "test_*.py"
```

Les tests locaux vérifient les scripts et les fichiers, mais ne remplacent pas les validations réalisées sur Oracle.

---

## 7. Résultats validés et limites

| Aspect | Statut |
|---|---|
| Chargement et contrôles relationnels | Vérifiés sur le laboratoire |
| Rôles et droits reporting/opérateur | Vérifiés par les campagnes |
| Comparaison des temps SQL | Vérifiée sur cinq passages, avec limites de résolution |
| Export et import Data Pump T0 | Vérifiés avec contrôles d'intégrité |
| Politiques d'audit | Configuration vérifiée ; événements complets non démontrés |
| Lectures logiques | 25 mesures relevées séparément après indexation |
| Coût d'insertion avec/sans index | Mesure définitive non validée |
| Coût de l'audit | Mesure définitive non validée |
| Incident T1 et RTO/RPO complet | Non réalisés sur une instance isolée |

Dans les bilans :

- `PASS` indique que les contrôles définis pour la phase ont réussi.
- `COLLECTE UNIQUEMENT` indique qu'il s'agit d'un relevé, sans validation opérationnelle complète.
- `NON TESTÉ` indique qu'une mesure ou une preuve manque.

Nous avons choisi de présenter ces limites clairement, afin que les conclusions restent fondées sur nos résultats réels.

---

## 8. Bilan de notre travail

Ce projet nous a permis de relier les notions d'administration Oracle à une démarche expérimentale : **protéger les données, documenter les changements, mesurer les performances avant de conclure et vérifier réellement une restauration**.

Les résultats les plus significatifs concernent :

- Le contrôle des accès et la séparation des responsabilités.
- Les améliorations observées sur les temps d'exécution SQL.
- La restauration logique vérifiée des **825 030 enregistrements**.

Les limites rencontrées constituent également des pistes d'amélioration pour de futurs essais : précision du chronométrage, scénario d'incident sur une instance isolée et mesure du coût des écritures et de l'audit.

---

<div align="center">

**Abderrahmane Maski · Acher El Hatimi**

*Projet de fin de module — Administration Oracle 19c*

**Encadrant : M. Mohamed BEN AHMED**  
**Année universitaire 2026–2027**

[**📄 Lire le rapport final**](rapport_projet.pdf) · [**📁 Consulter les preuves**](preuves/) · [**📚 Documentation**](docs/)

</div>
