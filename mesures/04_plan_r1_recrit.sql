@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID' and table_name='COMMANDES' and status='VALID' and visibility='VISIBLE';
 if n<>1 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
-- ETAPE C : comparer le plan de la variante R1 avec le plan reference.
SET LINESIZE 220
spool preuves/03_optimisation/plan_r1_recrit_&stamp..log create
EXPLAIN PLAN SET STATEMENT_ID='R1_REWRITE' FOR
SELECT c.id_commande,c.date_commande,c.statut,
       SUM(l.quantite*l.prix_unitaire) montant_total
FROM (
 SELECT id_commande,date_commande,statut
 FROM commandes WHERE id_client=51
 AND date_commande>=DATE '2025-01-01'
 AND date_commande<DATE '2026-01-01'
 ORDER BY date_commande DESC,id_commande DESC
 FETCH FIRST 20 ROWS ONLY
) c JOIN lignes_commande l ON l.id_commande=c.id_commande
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R1_REWRITE','TYPICAL'));
PROMPT R1 typique 18404
EXPLAIN PLAN SET STATEMENT_ID='R1B_REWRITE' FOR
SELECT c.id_commande,c.date_commande,c.statut,
       SUM(l.quantite*l.prix_unitaire) montant_total
FROM (
 SELECT id_commande,date_commande,statut
 FROM commandes WHERE id_client=18404
 AND date_commande>=DATE '2025-01-01'
 AND date_commande<DATE '2026-01-01'
 ORDER BY date_commande DESC,id_commande DESC
 FETCH FIRST 20 ROWS ONLY
) c JOIN lignes_commande l ON l.id_commande=c.id_commande
GROUP BY c.id_commande,c.date_commande,c.statut
ORDER BY c.date_commande DESC,c.id_commande DESC;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'R1B_REWRITE','TYPICAL'));
SPOOL OFF
