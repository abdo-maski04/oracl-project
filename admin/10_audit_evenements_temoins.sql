prompt BLOQUE - validation explicite requise, voir docs/FINALISATION_TECHNIQUE.md
exit failure rollback
@@../sql/garde_projet.sql
-- APP_OWNER1, apres activation des politiques, sur jeu de donnees synthetiques.
-- Ces deux instructions sont annulees : audit possible meme si transaction
-- annulee (depend configuration et journalisation). L'incident COMMITTE
-- est le test principal du projet.
SET ECHO ON
SET TIMING ON
spool preuves/04_securite/preuve_evenements_audit_&stamp..log create
SAVEPOINT debut_test_audit;
UPDATE produits SET prix_courant=prix_courant WHERE 1=0;
-- ligne de commande existante: sous app owner la suppression doit etre permise.
DELETE FROM lignes_commande WHERE 1=0;
ROLLBACK TO debut_test_audit;
SPOOL OFF

exit success rollback
