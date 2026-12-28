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
