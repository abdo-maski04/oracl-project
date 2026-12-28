-- Apres installation uniquement, comptes toujours verrouilles pour les clients.
whenever sqlerror exit failure rollback
set define off
declare
 n number;
begin
 select count(*) into n from v$database where name='ORCL' and cdb='NO' and open_mode='READ WRITE';
 if n<>1 then raise_application_error(-20107,'Mauvaise cible'); end if;
 select count(*) into n from dba_users where username in ('APP_OPERATEUR','APP_REPORTING') and default_tablespace='TS_PROJET_ORACLE' and profile='PROFIL_APPLI' and authentication_type='NONE' and account_status='LOCKED';
 if n<>2 then raise_application_error(-20108,'Clients inattendus'); end if;
 select count(*) into n from dba_objects where owner='APP_OWNER1' and status='VALID' and
 ((object_type='TABLE' and object_name in ('CLIENTS','PRODUITS','COMMANDES','LIGNES_COMMANDE','CATEGORIES'))
 or (object_type='VIEW' and object_name in ('V_REPORT_COMMANDES','V_REPORT_LIGNES','V_REPORT_PRODUITS','V_REPORT_CATEGORIES','V_REPORT_CLIENTS_ANONYMES'))
 or (object_type='PROCEDURE' and object_name='RECHERCHER_CLIENTS'));
 if n<>11 then raise_application_error(-20109,'Verifier tables, vues et procedure liee'); end if;
 select count(*) into n from dba_roles where role in ('ROLE_REPORTING','ROLE_OPERATEUR');
 if n<>2 then raise_application_error(-20110,'Roles absents'); end if;
 select count(*) into n from dba_role_privs where granted_role in ('ROLE_OPERATEUR','ROLE_REPORTING')
 and grantee not in ('APP_OPERATEUR','APP_REPORTING');
 if n>0 then raise_application_error(-20111,'Roles partages, revoir les droits'); end if;
end;
/
GRANT SELECT ON APP_OWNER1.PRODUITS TO ROLE_OPERATEUR;
GRANT INSERT, SELECT ON APP_OWNER1.COMMANDES TO ROLE_OPERATEUR;
GRANT INSERT, SELECT ON APP_OWNER1.LIGNES_COMMANDE TO ROLE_OPERATEUR;
GRANT UPDATE (STATUT) ON APP_OWNER1.COMMANDES TO ROLE_OPERATEUR;
GRANT EXECUTE ON APP_OWNER1.RECHERCHER_CLIENTS TO ROLE_OPERATEUR;
GRANT SELECT ON APP_OWNER1.V_REPORT_COMMANDES TO ROLE_REPORTING;
GRANT SELECT ON APP_OWNER1.V_REPORT_LIGNES TO ROLE_REPORTING;
GRANT SELECT ON APP_OWNER1.V_REPORT_PRODUITS TO ROLE_REPORTING;
GRANT SELECT ON APP_OWNER1.V_REPORT_CATEGORIES TO ROLE_REPORTING;
GRANT SELECT ON APP_OWNER1.V_REPORT_CLIENTS_ANONYMES TO ROLE_REPORTING;
GRANT CREATE SESSION TO APP_OPERATEUR, APP_REPORTING;
GRANT ROLE_OPERATEUR TO APP_OPERATEUR;
GRANT ROLE_REPORTING TO APP_REPORTING;
ALTER USER APP_OPERATEUR DEFAULT ROLE ROLE_OPERATEUR;
ALTER USER APP_REPORTING DEFAULT ROLE ROLE_REPORTING;
exit success
