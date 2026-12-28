-- Installation initiale uniquement. Utiliser une session SQL*Plus neuve sur PC1.
-- Les DDL Oracle valident implicitement. Ne pas relancer apres un arret partiel.
whenever oserror exit failure rollback
whenever sqlerror exit failure rollback
set echo off verify off define off serveroutput on
declare
  n number;
  etape varchar2(100) := 'preconditions';
begin
  select count(*) into n from v$database
   where name='ORCL' and cdb='NO' and open_mode='READ WRITE' and database_role='PRIMARY';
  if n<>1 then raise_application_error(-20201,'Cible ORCL non-CDB primaire attendue'); end if;

  select count(*) into n from session_privs where privilege='AUDIT SYSTEM';
  if n=0 and user<>'SYS' then
    select count(*) into n from session_roles where role='AUDIT_ADMIN';
    if n=0 then raise_application_error(-20202,'Droits audit insuffisants'); end if;
  end if;

  select count(distinct object_name) into n from dba_objects
   where owner='APP_OWNER1' and object_type='TABLE' and status='VALID'
     and object_name in ('COMMANDES','LIGNES_COMMANDE','PRODUITS');
  if n<>3 then raise_application_error(-20203,'Tables APP_OWNER1 absentes ou invalides'); end if;

  select count(*) into n from audit_unified_policies
   where policy_name in ('POL_SUPPRESSIONS_ECOM','POL_PRODUITS_UPDATE',
                         'POL_INSERT_LIGNES_ECOM','POL_ECHECS_CONNEXION');
  if n<>0 then raise_application_error(-20204,'Politique existante. Verifier avec 03 avant toute intervention'); end if;

  select count(*) into n from audit_unified_policies
   where policy_name='ORA_LOGON_FAILURES' and audit_option='LOGON';
  if n<>1 then raise_application_error(-20205,'Action LOGON predefinie introuvable ou ambigue'); end if;

  select case when count(*)=1 and count(case when enabled_option='BY USER' and entity_type='USER'
          and entity_name='ALL USERS' and success='NO' and failure='YES' then 1 end)=1
          then 1 else 0 end into n
    from audit_unified_enabled_policies where policy_name='ORA_LOGON_FAILURES';
  if n<>1 then raise_application_error(-20206,'ORA_LOGON_FAILURES doit couvrir ALL USERS en echec seulement'); end if;

  etape := 'creation POL_SUPPRESSIONS_ECOM';
  execute immediate 'CREATE AUDIT POLICY POL_SUPPRESSIONS_ECOM ACTIONS DELETE ON APP_OWNER1.COMMANDES, DELETE ON APP_OWNER1.LIGNES_COMMANDE';
  etape := 'creation POL_PRODUITS_UPDATE';
  execute immediate 'CREATE AUDIT POLICY POL_PRODUITS_UPDATE ACTIONS UPDATE ON APP_OWNER1.PRODUITS';
  etape := 'creation POL_INSERT_LIGNES_ECOM';
  execute immediate 'CREATE AUDIT POLICY POL_INSERT_LIGNES_ECOM ACTIONS INSERT ON APP_OWNER1.LIGNES_COMMANDE';

  etape := 'activation POL_SUPPRESSIONS_ECOM';
  execute immediate 'AUDIT POLICY POL_SUPPRESSIONS_ECOM';
  etape := 'activation POL_PRODUITS_UPDATE';
  execute immediate 'AUDIT POLICY POL_PRODUITS_UPDATE';
exception
  when others then
    dbms_output.put_line('Arret pendant '||etape||'. Examiner les politiques sans relancer les DDL.');
    raise;
end;
/
-- Le verificateur termine la session. En cas de fichier manquant, sortir en erreur.
@@03_audit_verifier.sql
exit failure rollback
