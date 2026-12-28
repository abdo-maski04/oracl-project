@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID';
 if n<>0 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
-- Executer sous APP_OWNER1, apres chargement ET AVANT index additionnel.
-- Historiser les plans (estimes) des 3 requetes; comparer au plan reel si autorise.
SET LINESIZE 220
SET PAGESIZE 200
SET TIMING ON
spool preuves/03_optimisation/plans_reference_&stamp..log create

PROMPT ==== PLAN R1 (gros client) ====
EXPLAIN PLAN SET STATEMENT_ID='R1_REF' FOR
SELECT c.id_commande,c.date_commande,c.statut,SUM(l.quantite*l.prix_unitaire) mt
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.id_client=51 AND c.date_commande>=DATE '2025-01-01'
AND c.date_commande<DATE '2026-01-01'
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC FETCH FIRST 20 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R1_REF','TYPICAL'));
PROMPT R1 typique 18404
EXPLAIN PLAN SET STATEMENT_ID='R1B_REF' FOR
SELECT c.id_commande,c.date_commande,c.statut,SUM(l.quantite*l.prix_unitaire) mt
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
WHERE c.id_client=18404 AND c.date_commande>=DATE '2025-01-01'
AND c.date_commande<DATE '2026-01-01'
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC FETCH FIRST 20 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R1B_REF','TYPICAL'));
PROMPT ==== PLAN R2 (1 an) ====
EXPLAIN PLAN SET STATEMENT_ID='R2_REF' FOR
SELECT TRUNC(c.date_commande,'MM') mois,p.id_categorie,
SUM(l.quantite*l.prix_unitaire) mt
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
JOIN produits p ON p.id_produit=l.id_produit
WHERE c.statut<>'ANNULEE'
AND c.date_commande>=DATE '2025-01-01' AND c.date_commande<DATE '2026-01-01'
GROUP BY TRUNC(c.date_commande,'MM'),p.id_categorie
ORDER BY mois,p.id_categorie;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R2_REF','TYPICAL'));
PROMPT R2 novembre
EXPLAIN PLAN SET STATEMENT_ID='R2B_REF' FOR
SELECT TRUNC(c.date_commande,'MM') mois,p.id_categorie,
SUM(l.quantite*l.prix_unitaire) mt
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
JOIN produits p ON p.id_produit=l.id_produit
WHERE c.statut<>'ANNULEE'
AND c.date_commande>=DATE '2025-11-01' AND c.date_commande<DATE '2025-12-01'
GROUP BY TRUNC(c.date_commande,'MM'),p.id_categorie
ORDER BY mois,p.id_categorie;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R2B_REF','TYPICAL'));
PROMPT ==== PLAN R3 (3 mois) ====
EXPLAIN PLAN SET STATEMENT_ID='R3_REF' FOR
SELECT p.id_produit,p.nom,SUM(l.quantite) qte
FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
JOIN produits p ON p.id_produit=l.id_produit
WHERE c.statut<>'ANNULEE'
AND c.date_commande>=DATE '2025-10-01' AND c.date_commande<DATE '2026-01-01'
GROUP BY p.id_produit,p.nom ORDER BY qte DESC,p.id_produit
FETCH FIRST 10 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R3_REF','TYPICAL'));
SPOOL OFF
