prompt BLOQUE - accord explicite et environnement de laboratoire isole requis
exit failure rollback
-- APP_OWNER1: restaurer les commandes et lignes absentes depuis copie T0.
-- A effectuer seulement apres import controle + droits de lecture accordes.
-- Les 100 commandes creees APRES T0 ne sont pas dans le dump : RPO 100.
SET TIMING ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
@@../sql/garde_projet.sql
spool preuves/05_reprise/reprise_&stamp..lst create
PROMPT Etat de la copie T0 importee
SELECT COUNT(*) AS commandes_dump FROM APP_RESTORE.COMMANDES;
SELECT COUNT(*) AS lignes_dump FROM APP_RESTORE.LIGNES_COMMANDE;
PROMPT Reconstruction a partir du dernier instant sauvegarde
INSERT INTO commandes(id_commande,id_client,date_commande,statut)
SELECT b.id_commande,b.id_client,b.date_commande,b.statut
FROM APP_RESTORE.COMMANDES b
WHERE NOT EXISTS (SELECT 1 FROM commandes t WHERE t.id_commande=b.id_commande);
INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT b.id_commande,b.id_produit,b.quantite,b.prix_unitaire
FROM APP_RESTORE.LIGNES_COMMANDE b
WHERE NOT EXISTS (SELECT 1 FROM lignes_commande t
  WHERE t.id_commande=b.id_commande AND t.id_produit=b.id_produit);
@@05_comparer_t0.sql
prompt Revoir les ecarts AVANT toute decision. Par defaut annulation.
rollback;
spool off
exit success rollback
