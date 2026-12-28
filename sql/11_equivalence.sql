@@../sql/garde_projet.sql
declare
 n number;
begin
 select count(*) into n from user_indexes where index_name='IX_COMMANDES_CLIENT_DATE_ID' and table_name='COMMANDES' and status='VALID' and visibility='VISIBLE';
 if n<>1 then raise_application_error(-20011,'Etat index incompatible'); end if;
end;
/
spool preuves/03_optimisation/equivalence_&stamp..log create
set linesize 180
prompt CLIENT 51
WITH orig AS (
 SELECT c.id_commande,c.date_commande,c.statut,
        SUM(l.quantite*l.prix_unitaire) montant_total
 FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
 WHERE c.id_client=51 AND c.date_commande>=DATE '2025-01-01'
   AND c.date_commande<DATE '2026-01-01'
 GROUP BY c.id_commande,c.date_commande,c.statut
 ORDER BY c.date_commande DESC,c.id_commande DESC FETCH FIRST 20 ROWS ONLY
), rew AS (
 SELECT c.id_commande,c.date_commande,c.statut,
        SUM(l.quantite*l.prix_unitaire) montant_total
 FROM (SELECT id_commande,date_commande,statut FROM commandes
       WHERE id_client=51 AND date_commande>=DATE '2025-01-01'
         AND date_commande<DATE '2026-01-01'
       ORDER BY date_commande DESC,id_commande DESC FETCH FIRST 20 ROWS ONLY) c
 JOIN lignes_commande l ON l.id_commande=c.id_commande
 GROUP BY c.id_commande,c.date_commande,c.statut
)
SELECT 'ORIG_MOINS_REWRITE' test,COUNT(*) differences FROM (SELECT * FROM orig MINUS SELECT * FROM rew)
UNION ALL
SELECT 'REWRITE_MOINS_ORIG',COUNT(*) FROM (SELECT * FROM rew MINUS SELECT * FROM orig);
-- Attendu 0 / 0. Une modification du modele peut annuler cette equivalence.
prompt CLIENT 18404
WITH orig AS (
 SELECT c.id_commande,c.date_commande,c.statut,
        SUM(l.quantite*l.prix_unitaire) montant_total
 FROM commandes c JOIN lignes_commande l ON l.id_commande=c.id_commande
 WHERE c.id_client=18404 AND c.date_commande>=DATE '2025-01-01'
   AND c.date_commande<DATE '2026-01-01'
 GROUP BY c.id_commande,c.date_commande,c.statut
 ORDER BY c.date_commande DESC,c.id_commande DESC FETCH FIRST 20 ROWS ONLY
), rew AS (
 SELECT c.id_commande,c.date_commande,c.statut,
        SUM(l.quantite*l.prix_unitaire) montant_total
 FROM (SELECT id_commande,date_commande,statut FROM commandes
       WHERE id_client=18404 AND date_commande>=DATE '2025-01-01'
         AND date_commande<DATE '2026-01-01'
       ORDER BY date_commande DESC,id_commande DESC FETCH FIRST 20 ROWS ONLY) c
 JOIN lignes_commande l ON l.id_commande=c.id_commande
 GROUP BY c.id_commande,c.date_commande,c.statut
)
SELECT 'ORIG_MOINS_REWRITE' test,COUNT(*) differences FROM (SELECT * FROM orig MINUS SELECT * FROM rew)
UNION ALL
SELECT 'REWRITE_MOINS_ORIG',COUNT(*) FROM (SELECT * FROM rew MINUS SELECT * FROM orig);
-- Attendu 0 / 0. Une modification du modele peut annuler cette equivalence.
spool off
