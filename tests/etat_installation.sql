-- Session SQL*Plus neuve. Aucune ecriture dans la base.
whenever sqlerror exit failure rollback
whenever oserror exit failure rollback
set transaction read only;
@@../sql/garde_projet.sql
spool preuves/01_installation/etat_&stamp..lst create
select user,sys_context('USERENV','DB_NAME') base from dual;
@@../sql/04_verifications.sql
@@../sql/08_controles_approfondis.sql
select index_name,status,visibility from user_indexes where table_name='COMMANDES';
select table_name,tablespace_name,last_analyzed from user_tables;
select privilege from session_privs order by privilege;
select tablespace_name,bytes,max_bytes from user_ts_quotas;
select table_name, index_name, column_position, column_name, descend
 from user_ind_columns where table_name='COMMANDES' order by index_name,column_position;
declare
 n number;
begin
 select count(*) into n from dual where (select count(*) from clients)=20000
 and (select count(*) from categories)=30 and (select count(*) from produits)=5000
 and (select count(*) from commandes)=200000 and (select count(*) from lignes_commande)=600000;
 if n<>1 then raise_application_error(-20002,'Volumes differents de T0'); end if;
 select count(*) into n from (select c.id_commande from commandes c left join lignes_commande l
 on l.id_commande=c.id_commande group by c.id_commande having count(l.id_produit)<>3);
 if n<>0 then raise_application_error(-20003,'Cardinalite commande incorrecte'); end if;
 select count(*) into n from user_constraints
 where status='ENABLED' and validated='VALIDATED'
 and table_name in ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE')
 and constraint_name in (
    'PK_CLIENTS','UQ_CLIENTS_EMAIL','PK_CATEGORIES',
    'UQ_CATEGORIES_NOM','PK_PRODUITS','FK_PRODUITS_CATEGORIES',
    'CK_PRODUITS_PRIX','PK_COMMANDES','FK_COMMANDES_CLIENTS',
    'CK_COMMANDES_STATUT','PK_LIGNES_COMMANDE','FK_LIGNES_COMMANDES',
    'FK_LIGNES_PRODUITS','CK_LIGNES_QUANTITE','CK_LIGNES_PRIX');
 if n<>15 then raise_application_error(-20004,'Contraintes absentes ou non validees'); end if;
 select count(*) into n from user_tables where tablespace_name='TS_PROJET_ORACLE'
 and table_name in ('CLIENTS','CATEGORIES','PRODUITS','COMMANDES','LIGNES_COMMANDE');
 if n<>5 then raise_application_error(-20005,'Emplacement des tables inattendu'); end if;
 select count(*) into n from user_ts_quotas
 where tablespace_name='TS_PROJET_ORACLE' and max_bytes=512*1024*1024;
 if n<>1 then raise_application_error(-20006,'Quota attendu de 512 Mio non confirme'); end if;
 select count(*) into n from session_privs where privilege='UNLIMITED TABLESPACE';
 if n<>0 then raise_application_error(-20007,'Quota contourne par UNLIMITED TABLESPACE'); end if;
end;
/
prompt FIN_VOLUMES_OK
spool off
exit success rollback
