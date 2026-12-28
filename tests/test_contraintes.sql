-- Executer sur APP_OWNER1. Erreurs attendues; toute tentative est annulee.
@@../sql/garde_projet.sql
WHENEVER SQLERROR CONTINUE NONE
SET ECHO ON
spool preuves/01_installation/contraintes_&stamp..log create
SAVEPOINT test_debut;
PROMPT CHECK: quantite invalide -> ORA-02290
INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
VALUES(1,5000,0,10);
PROMPT CHECK: statut invalide -> ORA-02290
UPDATE commandes SET statut='PERDUE' WHERE id_commande=1;
PROMPT UNIQUE: email deja existant -> ORA-00001
INSERT INTO clients(id_client,nom,email) VALUES(9999999,'TEST','client000001@example.test');
PROMPT FK: client introuvable -> ORA-02291
INSERT INTO commandes(id_commande,id_client,date_commande,statut)
VALUES(999999999,999999999,DATE '2025-01-01','PAYEE');
ROLLBACK TO test_debut;
SPOOL OFF
exit success rollback
