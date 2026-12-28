-- Apres installation : reporting actif, operateur encore verrouille sans authentification.
whenever sqlerror exit failure rollback
set define off
declare
 n number;
begin
 select count(*) into n from v$database where name='ORCL' and cdb='NO' and open_mode='READ WRITE';
 if n<>1 then raise_application_error(-20107,'Mauvaise cible'); end if;

 select count(*) into n from dba_users
 where username='APP_REPORTING'
   and account_status='OPEN' and authentication_type='PASSWORD'
   and default_tablespace='TS_PROJET_ORACLE' and profile='PROFIL_APPLI';
 if n<>1 then
   raise_application_error(-20108,'APP_REPORTING absent ou non conforme : OPEN/PASSWORD, TS_PROJET_ORACLE, PROFIL_APPLI attendus');
 end if;

 select count(*) into n from dba_users
 where username='APP_OPERATEUR'
   and account_status='LOCKED' and authentication_type='NONE'
   and default_tablespace='TS_PROJET_ORACLE' and profile='PROFIL_APPLI';
 if n<>1 then
   raise_application_error(-20112,'APP_OPERATEUR absent ou non conforme : LOCKED/NONE, TS_PROJET_ORACLE, PROFIL_APPLI attendus');
 end if;

 select count(*) into n from dba_objects where owner='APP_OWNER1' and status='VALID' and
 ((object_type='TABLE' and object_name in ('CLIENTS','PRODUITS','COMMANDES','LIGNES_COMMANDE','CATEGORIES'))
 or (object_type='VIEW' and object_name in ('V_REPORT_COMMANDES','V_REPORT_LIGNES','V_REPORT_PRODUITS','V_REPORT_CATEGORIES','V_REPORT_CLIENTS_ANONYMES'))
 or (object_type='PROCEDURE' and object_name='RECHERCHER_CLIENTS'));
 if n<>11 then raise_application_error(-20109,'Verifier tables, vues et procedure liee'); end if;
 select count(*) into n from dba_roles where role in ('ROLE_REPORTING','ROLE_OPERATEUR');
 if n<>2 then raise_application_error(-20110,'Roles absents'); end if;

 -- Seul SYS peut administrer ces roles. Chaque client garde son role sans delegation.
 select count(*) into n from dba_role_privs
 where granted_role in ('ROLE_OPERATEUR','ROLE_REPORTING')
   and (grantee is null or admin_option is null or not (
     (grantee='SYS' and admin_option='YES')
     or (grantee='APP_OPERATEUR' and granted_role='ROLE_OPERATEUR' and admin_option='NO')
     or (grantee='APP_REPORTING' and granted_role='ROLE_REPORTING' and admin_option='NO')
   ));
 if n>0 then
   raise_application_error(-20111,'Beneficiaire, role ou option administration non autorise');
 end if;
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
