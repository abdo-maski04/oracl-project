# Suivi de reprise
Revue statique des paramètres effectuée. Export de APP_OWNER1, import limité aux tables vers APP_RESTORE avec remappage de TS_PROJET_ORACLE vers TS_REPRISE. Disponibilité du répertoire et du tablespace cible NON TESTÉE. Les journaux et dumps restent locaux.

| Étape | État | Preuve requise |
|---|---|---|
| Export T0 | NON TESTÉ | SCN, instant, code retour, volumes, empreintes |
| Contrôle | NON TESTÉ | SQLFILE et import de répétition autorisé |
| Incident | NON TESTÉ | Accord, témoins T1 et horodatage COMMIT |
| Restauration | NON TESTÉ | Accord, écarts dans les deux sens et contraintes |
| RTO et perte observée | NON TESTÉ | Instants serveur et décompte des témoins |
