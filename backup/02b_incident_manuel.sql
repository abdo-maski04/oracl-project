prompt BLOQUE - accord explicite et environnement de laboratoire isole requis
exit failure rollback
@@../sql/garde_projet.sql
spool preuves/05_reprise/incident_&stamp..lst create
declare
 n number;
begin
 select count(*) into n from commandes where id_commande between 800000001 and 800000100;
 if n<>100 then raise_application_error(-20070,'T1 absent'); end if;
 select count(*) into n from lignes_commande where id_commande between 800000001 and 800000100;
 if n<>300 then raise_application_error(-20071,'T1 incomplet'); end if;
end;
/
DELETE FROM lignes_commande l WHERE EXISTS (
 SELECT 1 FROM commandes c WHERE c.id_commande=l.id_commande
 AND c.date_commande>=DATE '2025-11-01' AND c.date_commande<DATE '2025-12-01');
DELETE FROM commandes WHERE date_commande>=DATE '2025-11-01'
 AND date_commande<DATE '2025-12-01';
COMMIT;
SELECT SYSTIMESTAMP incident_commit FROM dual;
SELECT COUNT(*) commandes_apres_incident FROM commandes;
SELECT COUNT(*) lignes_apres_incident FROM lignes_commande;
SPOOL OFF

exit success rollback
