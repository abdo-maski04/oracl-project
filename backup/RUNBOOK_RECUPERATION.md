# Exercice de reprise isolé

Aucun incident ni import sur ORCL partagée. L'exercice exige une copie isolée reproduisant les noms du laboratoire, un accord explicite pour l'incident et un autre pour la restauration. Les scripts 02, 02b et 04 quittent SQL*Plus sans intervention. Une version d'exécution doit être revue séparément. Ne jamais lancer le dossier en lot.

## T0 — préparation

1. DBA habilité, vérifier backup/00_directory_admin.sql et backup/01_preparer_schema_restaure.sql. DP_ECOM doit viser un dossier serveur privé et vide pour cette campagne. Vérifier les droits Oracle sur le dossier et les droits DIRECTORY. Refuser tout fichier préexistant et tout schéma cible occupé. Vérifier les tablespaces réels des segments et la place pour le dump, TEMP et TS_REPRISE séparé. L'espace du projet ne finance pas la restauration.
2. Suspendre les écritures. Conserver SCN et SYSTIMESTAMP sur la même horloge, les cinq comptages et les totaux mensuels. Vérifier la capacité UNDO. Après validation de la sauvegarde prévue, saisir le SCN relevé. Depuis la racine, les utilitaires demandent leur secret dans une invite masquée.
~~~powershell
$scn = [long](Read-Host 'SCN T0')
expdp APP_OWNER1@//127.0.0.1:1521/orcl parfile=backup/export_t0.par flashback_scn=$scn
~~~
3. Vérifier code retour, absence d'erreurs, fin du job et nombres exportés. Conserver localement les empreintes SHA-256 des pièces. Avec le compte Data Pump habilité, examiner le DDL sans l'appliquer avec SQLFILE. Ce contrôle de métadonnées ne prouve pas la restaurabilité. Exiger une répétition de restauration autorisée sur cible jetable distincte avant l'incident.
~~~powershell
$admin = Read-Host 'Compte Data Pump habilite'
impdp "$admin@//127.0.0.1:1521/orcl" parfile=backup/import_t0_restauration.par sqlfile=controle_t0.sql logfile=controle_t0.log
~~~

## T1 et reprise — points d'arrêt obligatoires

4. Après validation, 02 prépare 100 commandes et 300 lignes datées de novembre. Vérifier T1. Enregistrer le nombre de lignes de novembre à risque. Aucun accord de suppression n'est acquis.
5. Uniquement après accord spécifique, la simulation 02b vise les lignes puis les commandes de novembre et valide la transaction. Noter l'instant du COMMIT sur l'horloge serveur. Geler les écritures.
6. Après accord distinct, importer dans APP_RESTORE vide sur TS_REPRISE. La commande correspond à la précédente sans les paramètres sqlfile et logfile. Ne jamais utiliser REPLACE ni TRUNCATE. Vérifier les cinq comptages et les contraintes de la copie avant tout rapprochement. Le DBA examine 03 pour limiter les droits temporaires aux deux tables.
7. La proposition 04 insère parents puis enfants absents et annule par défaut. Exiger les quatre différences MINUS à zéro, les contraintes valides et zéro orpheline. Un écart doit interrompre la reprise. Une validation persistante exige une décision explicite. Après validation effective, refaire 05, les cinq comptages et un test métier, puis dater le retour du service. Faire revoir les droits temporaires.
8. RTO observé en secondes = retour du service vérifié moins instant de l'incident. Fenêtre de perte observée = incident moins T0 cohérent, à distinguer de la durée de l'import. Perte T1 = comptages des identifiants témoins avant incident moins témoins retrouvés, séparément pour les commandes et leurs lignes. Consigner aussi les éventuelles pertes hors témoins. Ne pas annoncer les objectifs comme des mesures.
