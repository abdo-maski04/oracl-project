prompt BLOQUE - accord explicite et environnement de laboratoire isole requis
exit failure rollback
-- IMPORTANT: Lancer UNIQUEMENT apres que expdp a termine avec succes.
-- UNIQUEMENT SUR LABORATOIRE. Destruction COMMITEE voulue par l'enonce.
-- Lancer sous APP_OWNER1. Les commandes ajoutées depuis T0 seront perdues.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET TIMING ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
@@../sql/garde_projet.sql
spool preuves/05_reprise/t1_&stamp..lst create
PROMPT ===== T0 doit etre reporte depuis le log expdp =====
SELECT SYSTIMESTAMP heure_activite FROM dual;
PROMPT ===== Etat AVANT nouvelles ecritures =====
SELECT COUNT(*) commandes_avant FROM commandes;
SELECT COUNT(*) lignes_avant FROM lignes_commande;
PROMPT ===== Insertion de 100 commandes norm. APRES T0 =====
INSERT INTO commandes(id_commande,id_client,date_commande,statut)
SELECT 800000000+LEVEL, 1+MOD(LEVEL*139,20000),
       DATE '2025-11-15' + MOD(LEVEL,10),'PAYEE'
FROM dual CONNECT BY LEVEL<=100;
INSERT INTO lignes_commande(id_commande,id_produit,quantite,prix_unitaire)
SELECT 800000000+n.n,1+MOD(n.n*67+l.num*137,5000),
       1+MOD(n.n+l.num,5),
       p.prix_courant
FROM (SELECT LEVEL n FROM dual CONNECT BY LEVEL<=100) n
CROSS JOIN (SELECT LEVEL num FROM dual CONNECT BY LEVEL<=3) l
JOIN produits p ON p.id_produit=1+MOD(n.n*67+l.num*137,5000);
COMMIT;
PROMPT ===== Etat T1 a noter = heure de l'incident =====
SELECT SYSTIMESTAMP heure_t1 FROM dual;
SELECT COUNT(*) commandes_t1 FROM commandes;
SELECT COUNT(*) lignes_t1 FROM lignes_commande;
PROMPT ===== Suppression ACCIDENTELLE SIMULEE: mois novembre 2025 =====
SELECT COUNT(*) commandes_a_effacer FROM commandes
WHERE date_commande>=DATE '2025-11-01' AND date_commande<DATE '2025-12-01';
SELECT COUNT(*) lignes_a_effacer FROM lignes_commande l
WHERE EXISTS (SELECT 1 FROM commandes c WHERE c.id_commande=l.id_commande
AND c.date_commande>=DATE '2025-11-01' AND c.date_commande<DATE '2025-12-01');
spool off
exit success rollback
