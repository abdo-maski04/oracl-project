-- Lecture seule, dans la session de reconciliation autorisee.
select 'COMMANDES MANQUANTS' test,count(*) ecarts from (select * from APP_RESTORE.COMMANDES minus select * from APP_OWNER1.COMMANDES);
select 'COMMANDES SUPPLEMENTAIRES' test,count(*) ecarts from (select * from APP_OWNER1.COMMANDES minus select * from APP_RESTORE.COMMANDES);
select count(*) as t1_restants from APP_OWNER1.COMMANDES where id_commande between 800000001 and 800000100;
select 'LIGNES_COMMANDE MANQUANTS' test,count(*) ecarts from (select * from APP_RESTORE.LIGNES_COMMANDE minus select * from APP_OWNER1.LIGNES_COMMANDE);
select 'LIGNES_COMMANDE SUPPLEMENTAIRES' test,count(*) ecarts from (select * from APP_OWNER1.LIGNES_COMMANDE minus select * from APP_RESTORE.LIGNES_COMMANDE);
select count(*) as t1_restants from APP_OWNER1.LIGNES_COMMANDE where id_commande between 800000001 and 800000100;
select count(*) as orphelines from APP_OWNER1.lignes_commande l where not exists
(select 1 from APP_OWNER1.commandes c where c.id_commande=l.id_commande);
select constraint_name,status,validated from user_constraints where table_name in ('COMMANDES','LIGNES_COMMANDE');
select count(*) contraintes_invalides from user_constraints
 where table_name in ('COMMANDES','LIGNES_COMMANDE') and (status<>'ENABLED' or validated<>'VALIDATED');
select systimestamp heure_verification from dual;
