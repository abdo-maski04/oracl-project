# Exploiter ORCL 19c sans réinstaller

ORCL est une non-CDB, service orcl. APP_OWNER1 porte les cinq tables. APP_OWNER est un compte distinct à préserver. Les anciens contrôles de provisionnement ne prouvent pas les droits du propriétaire actif. Les scripts de création et le premier installateur sont désactivés sur cette installation.

Depuis la racine, ouvrir deux sessions distinctes, sans mot de passe sur la ligne de commande. Utiliser un terminal sans transcription. Changer d'abord le secret divulgué avec la commande interactive PASSWORD depuis la session propriétaire, hors spool.

~~~powershell
sqlplus -L "/ as sysdba" '@admin/verifier_orcl19.sql'
sqlplus -L APP_OWNER1@//127.0.0.1:1521/orcl '@tests/etat_installation.sql'
~~~

Le premier contrôle est réservé au DBA local habilité. Vérifier le quota réel de 512 Mio attendu sur TS_PROJET_ORACLE, les segments, le profil effectif, TEMP, les privilèges directs, hérités et PUBLIC. Le datafile fixe de 576 Mio ne garantit pas l'espace restant. Contrôler le libre avant tout index. L'absence de quota ou UNLIMITED TABLESPACE impose une revue. Ni les privilèges ANY ni DBA ne sont nécessaires aux comptes métier.

Le second contrôle vérifie les volumes, contraintes et distributions. Relire les fichiers horodatés dans preuves/02_administration et preuves/01_installation. Conserver les sorties brutes localement. Les anciens modèles de création, les changements de droits, de profils et de politique nécessitent une décision DBA distincte. Ne pas relancer les comptes ni le chargement. Vérifier les droits existants avant toute intervention sur les rôles.

## Collecte isolée par le lanceur

Sur PC1, la commande .\Oracle.cmd administration lance exclusivement la lecture DBA sur ORCL via authentification Windows. Vérifier le rôle primaire, le statut de TS_PROJET_ORACLE, le quota propre à APP_OWNER1 et ses segments. Les droits sur APP_OWNER restent hors périmètre. .\Oracle.cmd installation ouvre une autre session sous APP_OWNER1, sans droits DBA. La phase vérifie la structure et échoue si le quota ou le placement ne correspond pas à la cible. Les tests de rôles sont séparés et supposent des comptes déjà habilités.

## Audit unifié

Le diagnostic fourni pour ORCL signale une politique Oracle active sur les échecs de connexion. Aucune politique de connexion supplémentaire n’est nécessaire. L’installateur ne touche jamais à ORA_LOGON_FAILURES. Le schéma actif reste APP_OWNER1.

| Politique | Action et cible | Activation initiale | SUCCESS / FAILURE |
|---|---|---|---|
| ORA_LOGON_FAILURES | LOGON | ALL USERS | NO / YES |
| POL_SUPPRESSIONS_ECOM | DELETE sur COMMANDES et LIGNES_COMMANDE | ALL USERS | YES / YES |
| POL_PRODUITS_UPDATE | UPDATE sur toute la table PRODUITS | ALL USERS | YES / YES |
| POL_INSERT_LIGNES_ECOM | INSERT sur LIGNES_COMMANDE | Définie, inactive | Aucune ligne d’activation |

POL_ECHECS_CONNEXION doit être absente. Le script 02 vérifie la cible primaire ORCL non-CDB ouverte en écriture, les droits d’administration de l’audit, les trois tables valides, l’absence des quatre noms personnalisés et la couverture des échecs de connexion avant le premier DDL. Utiliser une session neuve sans transaction en attente et sans autre administrateur en train de modifier les politiques.

### Installation initiale unique sur PC1

Depuis la racine, dans PowerShell avec un compte Windows local autorisé, après accord de déploiement uniquement.

~~~powershell
$env:ORACLE_SID = 'ORCL'
sqlplus -L "/ as sysdba" '@admin/02_audit_unifie.sql'
~~~

Le script crée les trois définitions avant toute activation, active seulement DELETE et UPDATE puis appelle 03. Les DDL Oracle effectuent des validations implicites. Une panne intermédiaire peut donc laisser une installation partielle. En cas d’erreur, ne pas relancer 02. Relever l’étape et lancer uniquement le contrôle ci-dessous. Tout nom existant bloque une nouvelle installation. Un DBA doit examiner les écarts avant de décider des seules étapes manquantes. Aucune correction destructive automatique.

### Vérification indépendante

~~~powershell
.\Oracle.cmd audit
~~~

Le lanceur exige AUDIT_POLICIES_OK et FIN_VERIFICATION_AUDIT dans une sortie complète sans erreur. Une ancienne collecte seule ne vaut pas PASS. L’appel direct de 03 écrit un nouveau fichier audit_<horodatage>.lst sous preuves/04_securite. Le lanceur garde ses propres fichiers dans sessions/. La présence d’événements récents ne suffit pas à prouver la configuration. Inversement, une politique active ne prouve pas qu’un événement particulier a été produit. Aucune purge ni modification des anciennes preuves.

Pour les essais de coût, relever OFF en premier sans lancer 07. Après autorisation distincte, le DBA pourra utiliser 08 pour passer uniquement INSERT à ON puis 07 pour revenir à OFF. Utiliser des sessions applicatives neuves à chaque changement. Le contrôle initial refuse volontairement ON. Après retour OFF, vérifier de nouveau avec 03. Ne jamais désactiver ORA_LOGON_FAILURES.

Références Oracle 19c — [définitions](https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/AUDIT_UNIFIED_POLICIES.html), [activations](https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/AUDIT_UNIFIED_ENABLED_POLICIES.html) et [droits de création](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/CREATE-AUDIT-POLICY-Unified-Auditing.html). Le contrôle évite la colonne ORACLE_SUPPLIED, ajoutée en 19.11 et indisponible sur 19.3.
